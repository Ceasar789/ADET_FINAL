import 'dart:ui_web' as ui_web;
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'dart:html' as html;

class FileViewerDialog extends StatefulWidget {
  final String fileUrl;
  final String fileName;
  final String fileType;

  const FileViewerDialog({
    super.key,
    required this.fileUrl,
    required this.fileName,
    required this.fileType,
  });

  static void show(
    BuildContext context, {
    required String fileUrl,
    required String fileName,
    required String fileType,
  }) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (_) => FileViewerDialog(
        fileUrl: fileUrl,
        fileName: fileName,
        fileType: fileType,
      ),
    );
  }

  @override
  State<FileViewerDialog> createState() => _FileViewerDialogState();
}

class _FileViewerDialogState extends State<FileViewerDialog> {
  late final String _viewerUrl;
  late final String _viewId;
  bool _isLoading = true;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _viewId = 'file-viewer-${DateTime.now().millisecondsSinceEpoch}';
    _viewerUrl = _buildViewerUrl();
    if (kIsWeb) {
      _registerWebViewer();
    }
  }

  String _fixUrl(String url) {
    if (url.isEmpty) return url;
    if (url.contains('localhost')) {
      url = url.replaceFirst('http://localhost', 'http://127.0.0.1');
    }
    if (!url.startsWith('http')) {
      url = 'http://127.0.0.1/ADET/backend/uploads/materials/$url';
    }
    return url;
  }

  String _buildViewerUrl() {
    final fixedUrl = _fixUrl(widget.fileUrl);
    final type = widget.fileType.toUpperCase();

    switch (type) {
      case 'PDF':
        // Use browser's native PDF viewer via iframe
        return fixedUrl;
      case 'DOCX':
      case 'DOC':
      case 'PPT':
      case 'PPTX':
        // Google Docs Viewer for Office files
        return 'https://docs.google.com/viewer?url=${Uri.encodeComponent(fixedUrl)}&embedded=true';
      case 'MP4':
      case 'AVI':
      case 'MOV':
      case 'MKV':
        // Direct URL for video
        return fixedUrl;
      default:
        return fixedUrl;
    }
  }

  bool get _isVideo {
    final type = widget.fileType.toUpperCase();
    return ['MP4', 'AVI', 'MOV', 'MKV'].contains(type);
  }

  void _registerWebViewer() {
    if (_isVideo) {
      // Register video element
      ui_web.platformViewRegistry.registerViewFactory(_viewId, (int viewId) {
        final videoElement = html.VideoElement()
          ..src = _fixUrl(widget.fileUrl)
          ..controls = true
          ..style.width = '100%'
          ..style.height = '100%'
          ..style.background = '#000';
        return videoElement;
      });
    } else {
      // Register iframe element
      ui_web.platformViewRegistry.registerViewFactory(_viewId, (int viewId) {
        final iframe = html.IFrameElement()
          ..src = _viewerUrl
          ..style.width = '100%'
          ..style.height = '100%'
          ..style.border = 'none'
          ..allowFullscreen = true;

        iframe.onLoad.listen((_) {
          if (mounted) setState(() => _isLoading = false);
        });

        iframe.onError.listen((_) {
          if (mounted)
            setState(() {
              _isLoading = false;
              _hasError = true;
            });
        });

        // Fallback: hide loading after 3 seconds
        Future.delayed(const Duration(seconds: 3), () {
          if (mounted) setState(() => _isLoading = false);
        });

        return iframe;
      });
    }
  }

  Color _getTypeColor() {
    switch (widget.fileType.toUpperCase()) {
      case 'PDF':
        return const Color(0xFFD85A30);
      case 'DOCX':
      case 'DOC':
        return Colors.blue;
      case 'PPT':
      case 'PPTX':
        return Colors.orange;
      case 'MP4':
      case 'AVI':
      case 'MOV':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }

  IconData _getTypeIcon() {
    switch (widget.fileType.toUpperCase()) {
      case 'PDF':
        return Icons.picture_as_pdf;
      case 'DOCX':
      case 'DOC':
        return Icons.description;
      case 'PPT':
      case 'PPTX':
        return Icons.slideshow;
      case 'MP4':
      case 'AVI':
      case 'MOV':
        return Icons.video_library;
      default:
        return Icons.insert_drive_file;
    }
  }

  void _downloadFile() {
    if (kIsWeb) {
      final fixedUrl = _fixUrl(widget.fileUrl);
      final anchor = html.AnchorElement()
        ..href = fixedUrl
        ..download = widget.fileName
        ..target = '_blank';
      html.document.body?.append(anchor);
      anchor.click();
      anchor.remove();
    }
  }

  void _openInNewTab() {
    if (kIsWeb) {
      html.window.open(_viewerUrl, '_blank');
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Container(
        width: screenSize.width * 0.85,
        height: screenSize.height * 0.88,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.3),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          children: [
            // ── Header ──────────────────────────────────────────
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              decoration: BoxDecoration(
                color: const Color(0xFF0d2b5c),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16),
                  topRight: Radius.circular(16),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: _getTypeColor(),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(_getTypeIcon(), color: Colors.white, size: 14),
                        const SizedBox(width: 6),
                        Text(
                          widget.fileType.toUpperCase(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      widget.fileName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  // Open in new tab
                  IconButton(
                    icon: const Icon(
                      Icons.open_in_new,
                      color: Colors.white70,
                      size: 20,
                    ),
                    tooltip: 'Open in new tab',
                    onPressed: _openInNewTab,
                  ),
                  // Download
                  IconButton(
                    icon: const Icon(
                      Icons.download,
                      color: Colors.white70,
                      size: 20,
                    ),
                    tooltip: 'Download',
                    onPressed: _downloadFile,
                  ),
                  // Close
                  IconButton(
                    icon: const Icon(
                      Icons.close,
                      color: Colors.white,
                      size: 22,
                    ),
                    tooltip: 'Close',
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),

            // ── Viewer Body ──────────────────────────────────────
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(16),
                  bottomRight: Radius.circular(16),
                ),
                child: Stack(
                  children: [
                    // Web viewer (iframe / video)
                    if (kIsWeb)
                      HtmlElementView(viewType: _viewId)
                    else
                      _buildNonWebFallback(),

                    // Loading overlay
                    if (_isLoading && !_isVideo)
                      Container(
                        color: Colors.white,
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              CircularProgressIndicator(
                                color: const Color(0xFF0d2b5c),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'Loading ${widget.fileType.toUpperCase()}...',
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                    // Error overlay
                    if (_hasError)
                      Container(
                        color: Colors.white,
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.error_outline,
                                size: 64,
                                color: Colors.red.shade300,
                              ),
                              const SizedBox(height: 16),
                              const Text(
                                'Failed to load file',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 8),
                              TextButton.icon(
                                onPressed: _openInNewTab,
                                icon: const Icon(Icons.open_in_new),
                                label: const Text('Open in new tab instead'),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),

            // ── Footer ──────────────────────────────────────────
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8F9FA),
                border: Border(top: BorderSide(color: Colors.grey.shade200)),
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(16),
                  bottomRight: Radius.circular(16),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton.icon(
                    onPressed: _openInNewTab,
                    icon: const Icon(Icons.open_in_new, size: 16),
                    label: const Text('Open in New Tab'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF0d2b5c),
                      side: const BorderSide(color: Color(0xFF0d2b5c)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton.icon(
                    onPressed: _downloadFile,
                    icon: const Icon(Icons.download, size: 16),
                    label: const Text('Download'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFFCC00),
                      foregroundColor: const Color(0xFF0d2b5c),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      elevation: 0,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNonWebFallback() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(_getTypeIcon(), size: 64, color: _getTypeColor()),
          const SizedBox(height: 16),
          const Text(
            'Preview only available on web',
            style: TextStyle(fontSize: 16),
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: _downloadFile,
            icon: const Icon(Icons.download),
            label: const Text('Download File'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0d2b5c),
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
