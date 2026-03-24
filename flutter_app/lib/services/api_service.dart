// ============================================================
//  services/api_service.dart — Komunikasi ke FastAPI backend
// ============================================================

import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/summary.dart';

class ApiService {
  // ── Ganti URL sesuai environment ───────────────────────────
  // Emulator Android : 'http://10.0.2.2:8000'
  // HP fisik (lokal) : 'http://192.168.1.10:8000'
  // Railway (deploy) : 'https://nama-app.railway.app'
  static const String baseUrl = 'http://192.168.1.10:8000';

  static const Duration timeout = Duration(minutes: 5);

  /// Kirim URL + bahasa ke backend, return Summary
  static Future<Summary> summarize(
    String url, {
    String language = 'auto',
    bool forceRefresh = false,
  }) async {
    final uri = Uri.parse('$baseUrl/summarize');

    try {
      final response = await http
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'url': url,
              'language': language,
              'force_refresh': forceRefresh,
            }),
          )
          .timeout(timeout);

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        return Summary.fromJson(json, url);
      }

      final error = jsonDecode(response.body);
      throw ApiException(error['detail'] ?? 'Terjadi kesalahan');

    } on ApiException {
      rethrow;
    } catch (e) {
      if (e.toString().contains('SocketException') ||
          e.toString().contains('Connection refused')) {
        throw ApiException('Tidak bisa koneksi ke server. Pastikan backend berjalan.');
      }
      if (e.toString().contains('TimeoutException')) {
        throw ApiException('Server terlalu lama merespons. Coba lagi.');
      }
      throw ApiException('Error: $e');
    }
  }

  /// Ambil daftar bahasa yang didukung dari backend
  static Future<List<Map<String, String>>> getLanguages() async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/languages'))
          .timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return List<Map<String, String>>.from(
          (data['languages'] as List).map((l) => {
            'code': l['code'].toString(),
            'label': l['label'].toString(),
          }),
        );
      }
    } catch (_) {}
    // Fallback kalau backend tidak bisa diakses
    return [
      {'code': 'auto', 'label': 'Same as video language'},
      {'code': 'Indonesian', 'label': 'Indonesian'},
      {'code': 'English', 'label': 'English'},
    ];
  }

  /// Cek apakah backend berjalan
  static Future<bool> checkHealth() async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/health'))
          .timeout(const Duration(seconds: 5));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}

class ApiException implements Exception {
  final String message;
  ApiException(this.message);

  @override
  String toString() => message;
}
