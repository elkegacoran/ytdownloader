// ============================================================
//  screens/result_screen.dart — Tampilkan hasil ringkasan
// ============================================================

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/summary.dart';
import '../services/api_service.dart';
import '../services/db_service.dart';
import '../services/pdf_service.dart';

class ResultScreen extends StatelessWidget {
  final Summary summary;

  const ResultScreen({super.key, required this.summary});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Hasil Ringkasan'),
        centerTitle: true,
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            onSelected: (value) async {
              if (value == 'pdf') {
                await PdfService.shareAsPdf(summary);
              } else if (value == 'text') {
                await PdfService.shareAsText(summary);
              } else if (value == 'refresh') {
                _refresh(context);
              }
            },
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: 'refresh',
                child: ListTile(
                  leading: Icon(Icons.refresh),
                  title: Text('Proses ulang'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuItem(
                value: 'pdf',
                child: ListTile(
                  leading: Icon(Icons.picture_as_pdf),
                  title: Text('Share sebagai PDF'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuItem(
                value: 'text',
                child: ListTile(
                  leading: Icon(Icons.text_snippet),
                  title: Text('Share sebagai Teks'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ],
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Info chips
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                // Source chip
                _chip(
                  context,
                  icon: summary.source == 'subtitle' ? Icons.subtitles : Icons.mic,
                  label: summary.source == 'subtitle' ? 'Subtitle' : 'Whisper',
                  color: summary.source == 'subtitle'
                      ? colors.primaryContainer
                      : colors.tertiaryContainer,
                  textColor: summary.source == 'subtitle'
                      ? colors.onPrimaryContainer
                      : colors.onTertiaryContainer,
                ),
                // Language chip
                _chip(
                  context,
                  icon: Icons.language,
                  label: summary.language == 'auto' ? 'Auto' : summary.language,
                  color: colors.secondaryContainer,
                  textColor: colors.onSecondaryContainer,
                ),
                // Cache chip
                if (summary.fromCache)
                  _chip(
                    context,
                    icon: Icons.bolt,
                    label: 'Dari cache',
                    color: colors.tertiaryContainer,
                    textColor: colors.onTertiaryContainer,
                  ),
                // Word count chip
                _chip(
                  context,
                  icon: Icons.text_fields,
                  label: '${summary.wordCount} kata',
                  color: colors.surfaceVariant,
                  textColor: colors.onSurfaceVariant,
                ),
              ],
            ),
            const SizedBox(height: 16),

            // URL
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.surfaceVariant.withOpacity(0.4),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: colors.outline.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  Icon(Icons.link, size: 16, color: colors.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      summary.url,
                      style: theme.textTheme.bodySmall?.copyWith(color: colors.primary),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Header ringkasan
            Row(
              children: [
                Icon(Icons.auto_awesome, size: 18, color: colors.primary),
                const SizedBox(width: 8),
                Text(
                  'Ringkasan',
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.copy, size: 18),
                  tooltip: 'Salin teks',
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: summary.summary));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Ringkasan disalin'),
                        behavior: SnackBarBehavior.floating,
                        duration: Duration(seconds: 2),
                      ),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Isi ringkasan
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: colors.outline.withOpacity(0.2)),
              ),
              child: SelectableText(
                summary.summary,
                style: theme.textTheme.bodyLarge?.copyWith(height: 1.7),
              ),
            ),
            const SizedBox(height: 24),

            // Tombol aksi
            OutlinedButton.icon(
              onPressed: () => PdfService.shareAsPdf(summary),
              icon: const Icon(Icons.picture_as_pdf),
              label: const Text('Simpan & Share PDF'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.tonalIcon(
              onPressed: () => PdfService.shareAsText(summary),
              icon: const Icon(Icons.share),
              label: const Text('Share sebagai Teks'),
              style: FilledButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _refresh(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Proses ulang?'),
        content: const Text('Akan mengabaikan cache dan memproses video dari awal.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Ya')),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    try {
      final newSummary = await ApiService.summarize(
        summary.url,
        language: summary.language,
        forceRefresh: true,
      );
      final saved = await DbService.save(newSummary);
      if (!context.mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => ResultScreen(summary: saved)),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal: $e'), behavior: SnackBarBehavior.floating),
      );
    }
  }

  Widget _chip(BuildContext context, {
    required IconData icon,
    required String label,
    required Color color,
    required Color textColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: textColor),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(fontSize: 12, color: textColor, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}
