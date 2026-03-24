// ============================================================
//  screens/home_screen.dart — Screen utama, input URL
// ============================================================

import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/db_service.dart';
import 'result_screen.dart';
import 'history_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _urlController = TextEditingController();
  bool _isLoading = false;
  String _loadingMessage = '';
  String _selectedLanguage = 'auto';
  List<Map<String, String>> _languages = [
    {'code': 'auto', 'label': 'Same as video language'},
    {'code': 'Indonesian', 'label': 'Indonesian'},
    {'code': 'English', 'label': 'English'},
  ];

  @override
  void initState() {
    super.initState();
    _loadLanguages();
  }

  Future<void> _loadLanguages() async {
    final langs = await ApiService.getLanguages();
    if (mounted) setState(() => _languages = langs);
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _summarize() async {
    final url = _urlController.text.trim();
    if (url.isEmpty) return;

    setState(() {
      _isLoading = true;
      _loadingMessage = 'Mengambil transkrip...';
    });

    // Update loading message secara bertahap
    Future.delayed(const Duration(seconds: 5), () {
      if (_isLoading && mounted) {
        setState(() => _loadingMessage = 'Transkripsi audio...\n(bisa beberapa menit)');
      }
    });
    Future.delayed(const Duration(seconds: 30), () {
      if (_isLoading && mounted) {
        setState(() => _loadingMessage = 'Meringkas dengan AI...');
      }
    });

    try {
      final summary = await ApiService.summarize(
        url,
        language: _selectedLanguage,
      );
      final saved = await DbService.save(summary);

      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ResultScreen(summary: saved)),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      _showError(e.message);
    } catch (e) {
      if (!mounted) return;
      _showError('Terjadi kesalahan: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Theme.of(context).colorScheme.error,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('YT Summarizer'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            tooltip: 'History',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const HistoryScreen()),
            ),
          ),
        ],
      ),
      body: _isLoading ? _buildLoading() : _buildForm(colors),
    );
  }

  Widget _buildForm(ColorScheme colors) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 24),

          Icon(Icons.play_circle_fill, size: 72, color: colors.primary),
          const SizedBox(height: 16),

          Text(
            'Ringkas Video YouTube',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'Paste URL video YouTube di bawah',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: colors.onSurface.withOpacity(0.6),
                ),
          ),
          const SizedBox(height: 32),

          // Input URL
          TextField(
            controller: _urlController,
            decoration: InputDecoration(
              hintText: 'https://youtube.com/watch?v=...',
              prefixIcon: const Icon(Icons.link),
              suffixIcon: IconButton(
                icon: const Icon(Icons.clear),
                onPressed: () => _urlController.clear(),
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              filled: true,
            ),
            keyboardType: TextInputType.url,
            onSubmitted: (_) => _summarize(),
          ),
          const SizedBox(height: 12),

          // Language picker
          DropdownButtonFormField<String>(
            value: _selectedLanguage,
            decoration: InputDecoration(
              labelText: 'Bahasa ringkasan',
              prefixIcon: const Icon(Icons.language),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              filled: true,
            ),
            items: _languages.map((lang) {
              return DropdownMenuItem(
                value: lang['code'],
                child: Text(lang['label']!),
              );
            }).toList(),
            onChanged: (value) {
              if (value != null) setState(() => _selectedLanguage = value);
            },
          ),
          const SizedBox(height: 16),

          // Tombol summarize
          FilledButton.icon(
            onPressed: _summarize,
            icon: const Icon(Icons.auto_awesome),
            label: const Text('Ringkas Sekarang'),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Info box
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: colors.surfaceVariant.withOpacity(0.5),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                _infoRow(Icons.bolt, 'Video yang sudah pernah diproses langsung dari cache'),
                const SizedBox(height: 8),
                _infoRow(Icons.subtitles, 'Video dengan subtitle → langsung diproses'),
                const SizedBox(height: 8),
                _infoRow(Icons.mic, 'Video tanpa subtitle → download audio + Whisper'),
                const SizedBox(height: 8),
                _infoRow(Icons.timer, 'Proses bisa 1-5 menit tergantung panjang video'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoading() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(strokeWidth: 3),
            const SizedBox(height: 32),
            Text(
              _loadingMessage,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 16),
            Text(
              'Jangan tutup aplikasi',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
                  ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 18, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: Theme.of(context).textTheme.bodySmall)),
      ],
    );
  }
}
