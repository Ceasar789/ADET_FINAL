<?php
require_once 'config.php';

if ($_SERVER['REQUEST_METHOD'] === 'GET') {
    $result = $mysqli->query('SELECT id, title, description, questions, teacher_id, created_at FROM quizzes ORDER BY created_at DESC');
    $quizzes = [];
    while ($row = $result->fetch_assoc()) {
        $row['questions'] = json_decode($row['questions'], true) ?: [];
        $quizzes[] = $row;
    }
    jsonResponse(['success' => true, 'quizzes' => $quizzes]);
}

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $input = requestBody();
    $action = sanitize($input['action'] ?? 'create');

    if ($action === 'create') {
        $id = sanitize($input['id'] ?? '');
        $title = sanitize($input['title'] ?? '');
        $description = sanitize($input['description'] ?? '');
        $teacher_id = intval($input['teacher_id'] ?? 0);

        if (empty($id) || empty($title) || $teacher_id <= 0) {
            jsonResponse(['success' => false, 'message' => 'ID, title, and teacher_id are required']);
        }

        $stmt = $mysqli->prepare('INSERT INTO quizzes (id, title, description, questions, teacher_id) VALUES (?, ?, ?, ?, ?)');
        $questions_json = '[]';
        $stmt->bind_param('ssssi', $id, $title, $description, $questions_json, $teacher_id);
        $saved = $stmt->execute();
        $stmt->close();

        if (!$saved) {
            jsonResponse(['success' => false, 'message' => 'Failed to create quiz']);
        }

        jsonResponse(['success' => true, 'message' => 'Quiz created']);
    }

    if ($action === 'save') {
        $id = sanitize($input['id'] ?? '');
        $title = sanitize($input['title'] ?? '');
        $description = sanitize($input['description'] ?? '');
        $questions = $input['questions'] ?? '[]';
        $teacher_id = intval($input['teacher_id'] ?? 0);

        if (empty($id) || $teacher_id <= 0) {
            jsonResponse(['success' => false, 'message' => 'ID and teacher_id are required']);
        }

        // Check if quiz exists
        $checkStmt = $mysqli->prepare('SELECT id FROM quizzes WHERE id = ?');
        $checkStmt->bind_param('s', $id);
        $checkStmt->execute();
        $exists = $checkStmt->get_result()->num_rows > 0;
        $checkStmt->close();

        if ($exists) {
            $stmt = $mysqli->prepare('UPDATE quizzes SET title = ?, description = ?, questions = ? WHERE id = ?');
            $stmt->bind_param('ssss', $title, $description, $questions, $id);
            $updated = $stmt->execute();
            $stmt->close();

            if (!$updated) {
                jsonResponse(['success' => false, 'message' => 'Failed to update quiz']);
            }
            jsonResponse(['success' => true, 'message' => 'Quiz updated']);
        } else {
            $stmt = $mysqli->prepare('INSERT INTO quizzes (id, title, description, questions, teacher_id) VALUES (?, ?, ?, ?, ?)');
            $stmt->bind_param('ssssi', $id, $title, $description, $questions, $teacher_id);
            $saved = $stmt->execute();
            $stmt->close();

            if (!$saved) {
                jsonResponse(['success' => false, 'message' => 'Failed to save quiz']);
            }
            jsonResponse(['success' => true, 'message' => 'Quiz saved']);
        }
    }

    if ($action === 'delete') {
        $id = sanitize($input['id'] ?? '');

        if (empty($id)) {
            jsonResponse(['success' => false, 'message' => 'Quiz id is required']);
        }

        $stmt = $mysqli->prepare('DELETE FROM quizzes WHERE id = ?');
        $stmt->bind_param('s', $id);
        $deleted = $stmt->execute();
        $stmt->close();

        if (!$deleted) {
            jsonResponse(['success' => false, 'message' => 'Failed to delete quiz']);
        }

        jsonResponse(['success' => true, 'message' => 'Quiz deleted']);
    }

    jsonResponse(['success' => false, 'message' => 'Invalid action']);
}

jsonResponse(['success' => false, 'message' => 'Invalid request method']);
?>
