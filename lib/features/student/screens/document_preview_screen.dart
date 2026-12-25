import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/design_system/app_colors.dart';
import '../../../core/design_system/app_spacing.dart';
import '../../../core/media/web_file_picker.dart';
import '../portal/student_portal_models.dart';
import '../portal/student_portal_repository.dart';
import '../widgets/student_page_scaffold.dart';

/// Dedicated Figma Document Preview screen for Bulletin PDF and Image
/// attachments. Uses native `Printing.raster` for inline PDF pages with
/// `Page X of Y` controls and pinch-to-zoom `InteractiveViewer`.
class DocumentPreviewScreen extends StatefulWidget {
  const DocumentPreviewScreen({
    required this.bulletin,
    this.repository,
    super.key,
  });

  final StudentBulletin bulletin;
  final StudentPortalRepository? repository;

  @override
  State<DocumentPreviewScreen> createState() => _DocumentPreviewScreenState();
}

class _DocumentPreviewScreenState extends State<DocumentPreviewScreen> {
  bool _loading = true;
  String? _error;
  Uint8List? _imageBytes;
  List<Uint8List> _pdfPages = const [];
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _loadDocument();
  }

  Future<void> _loadDocument() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final bulletin = widget.bulletin;
      if (bulletin.hasInlineAttachment && widget.repository != null) {
        final attachment = await widget.repository!.getBulletinAttachment(
          bulletin.id,
        );
        if (!mounted) return;
        if (attachment == null) {
          setState(() {
            _error = 'Attached document is unavailable.';
            _loading = false;
          });
          return;
        }
        final bytes = decodeBase64OrDataUrl(attachment.dataBase64);
        if (bytes == null) {
          setState(() {
            _error = 'Unable to decode the attached document.';
            _loading = false;
          });
          return;
        }
        if (attachment.isPdf) {
          final pages = <Uint8List>[];
          await for (final page in Printing.raster(bytes, dpi: 150)) {
            pages.add(await page.toPng());
          }
          if (!mounted) return;
          if (pages.isEmpty) {
            setState(() {
              _error = 'This PDF document has no renderable pages.';
              _loading = false;
            });
            return;
          }
          setState(() {
            _pdfPages = pages;
            _currentPage = 0;
            _loading = false;
          });
        } else {
          setState(() {
            _imageBytes = bytes;
            _loading = false;
          });
        }
        return;
      }

      if (bulletin.attachmentUrl != null) {
        setState(() => _loading = false);
        return;
      }

      setState(() {
        _error = 'No attachment found for this announcement.';
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Unable to render this document right now.';
        _loading = false;
      });
    }
  }

  Future<void> _openExternalLink() async {
    final raw = widget.bulletin.attachmentUrl;
    if (raw == null) return;
    final uri = Uri.tryParse(raw);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final bulletin = widget.bulletin;
    final isClub = bulletin.isClub;
    final accent = isClub
        ? (AppColors.isDark(context)
              ? const Color(0xFFFB923C)
              : const Color(0xFFEA580C))
        : AppColors.accentOf(context);
    final fileName = bulletin.attachmentName ?? 'Attached Document';
    final isPdf = bulletin.isPdfAttachment;

    return Scaffold(
      key: const ValueKey('student-document-preview-screen'),
      backgroundColor: AppColors.backgroundOf(context),
      appBar: AppBar(
        backgroundColor: AppColors.surfaceOf(context),
        surfaceTintColor: AppColors.surfaceOf(context),
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          key: const ValueKey('document-preview-back'),
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).pop(),
          icon: Icon(Icons.arrow_back, color: AppColors.inkOf(context)),
        ),
        title: Text(
          'Document Preview',
          style: TextStyle(
            color: AppColors.inkOf(context),
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: AppColors.borderOf(context)),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              StudentCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        isPdf
                            ? Icons.description_outlined
                            : Icons.image_outlined,
                        color: accent,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            fileName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppColors.inkOf(context),
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            bulletin.authorLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppColors.mutedOf(context),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        isPdf ? 'PDF' : 'IMAGE',
                        style: TextStyle(
                          color: accent,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Expanded(
                child: StudentCard(
                  padding: const EdgeInsets.all(12),
                  child: _buildPreviewContent(context, accent, isPdf),
                ),
              ),
              if (_pdfPages.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.sm),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      onPressed: _currentPage > 0
                          ? () => setState(() => _currentPage -= 1)
                          : null,
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Text(
                      'Page ${_currentPage + 1} of ${_pdfPages.length}',
                      style: TextStyle(
                        color: AppColors.inkOf(context),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    IconButton(
                      onPressed: _currentPage < _pdfPages.length - 1
                          ? () => setState(() => _currentPage += 1)
                          : null,
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPreviewContent(
    BuildContext context,
    Color accent,
    bool isPdf,
  ) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.description_outlined,
                size: 40,
                color: AppColors.mutedOf(context),
              ),
              const SizedBox(height: 12),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.mutedOf(context),
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_imageBytes != null) {
      return InteractiveViewer(
        minScale: 0.8,
        maxScale: 4.0,
        child: Center(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.memory(
              _imageBytes!,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => const Center(
                child: Text('Unable to display this image.'),
              ),
            ),
          ),
        ),
      );
    }

    if (_pdfPages.isNotEmpty) {
      return InteractiveViewer(
        minScale: 0.8,
        maxScale: 4.0,
        child: Center(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.memory(
              _pdfPages[_currentPage],
              fit: BoxFit.contain,
            ),
          ),
        ),
      );
    }

    final url = widget.bulletin.attachmentUrl;
    if (url != null && !isPdf) {
      return InteractiveViewer(
        minScale: 0.8,
        maxScale: 4.0,
        child: Center(
          child: Image.network(
            url,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => _externalLinkFallback(context, accent),
          ),
        ),
      );
    }

    return _externalLinkFallback(context, accent);
  }

  Widget _externalLinkFallback(BuildContext context, Color accent) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.open_in_new_rounded, size: 40, color: accent),
            const SizedBox(height: 12),
            Text(
              widget.bulletin.attachmentName ?? 'External Document',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.inkOf(context),
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Tap below to open the linked document in your viewer.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.mutedOf(context), fontSize: 13),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _openExternalLink,
              icon: const Icon(Icons.open_in_new, size: 18),
              label: const Text('Open Document'),
            ),
          ],
        ),
      ),
    );
  }
}
