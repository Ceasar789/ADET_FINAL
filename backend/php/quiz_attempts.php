<?php
require_once 'config.php';

if ($_SERVER['REQUEST_METHOD'] === 'GET') {
    $quiz_id = $_GET['quiz_id'] ?? '';
    
    if (empty($quiz_id)) {
        jsonResponse(['success' => false, 'message' => 'Quiz ID is required']);
    }
    
    $stmt = $mysqli->prepare("SELECT * FROM quiz_attempts WHERE quiz_id = ? ORDER BY submitted_at DESC");
    $stmt->bind_param('s', $quiz_id);
    $stmt->execute();
    $result = $stmt->get_result();
    $attempts = [];
    while ($row = $result->fetch_assoc()) {
        $row['answers'] = json_decode($row['answers'], true) ?: [];
        $attempts[] = $row;
    }
    $stmt->close();
    
    jsonResponse(['success' => true, 'attempts' => $attempts]);
}

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $input = requestBody();
    $action = $input['action'] ?? 'save';
    
    if ($action === 'save') {
        $quiz_id = sanitize($input['quiz_id'] ?? '');
        $student_email = sanitize($input['student_email'] ?? '');
        $student_name = sanitize($input['student_name'] ?? '');
        $answers = json_encode($input['answers'] ?? []);
        $score_correct = intval($input['score_correct'] ?? 0);
        $score_total = intval($input['score_total'] ?? 0);
        $score_percent = floatval($input['score_percent'] ?? 0);
        
        if (empty($quiz_id) || empty($student_email)) {
            jsonResponse(['success' => false, 'message' => 'Quiz ID and student email are required']);
        }
        
        $checkStmt = $mysqli->prepare("SELECT id FROM quiz_attempts WHERE quiz_id = ? AND student_email = ?");
        $checkStmt->bind_param('ss', $quiz_id, $student_email);
        $checkStmt->execute();
        $exists = $checkStmt->get_result()->num_rows > 0;
        $checkStmt->close();
        
        if ($exists) {
            $stmt = $mysqli->prepare("UPDATE quiz_attempts SET answers = ?, score_correct = ?, score_total = ?, score_percent = ?, student_name = ? WHERE quiz_id = ? AND student_email = ?");
            $stmt->bind_param('siidsss', $answers, $score_correct, $score_total, $score_percent, $student_name, $quiz_id, $student_email);
        } else {
            $stmt = $mysqli->prepare("INSERT INTO quiz_attempts (quiz_id, student_email, student_name, answers, score_correct, score_total, score_percent) VALUES (?, ?, ?, ?, ?, ?, ?)");
            $stmt->bind_param('ssssdii', $quiz_id, $student_email, $student_name, $answers, $score_correct, $score_total, $score_percent);
        }
        
        $saved = $stmt->execute();
        $stmt->close();
        
        if ($saved) {
            jsonResponse(['success' => true, 'message' => 'Quiz attempt saved']);
        } else {
            jsonResponse(['success' => false, 'message' => 'Failed to save: ' . $mysqli->error]);
        }
    }
    
    jsonResponse(['success' => false, 'message' => 'Invalid action']);
}

jsonResponse(['success' => false, 'message' => 'Invalid request method']);
?>