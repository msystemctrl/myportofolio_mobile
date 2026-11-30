import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:myportofolio_mobile/config.dart';
import 'package:myportofolio_mobile/models/experience.dart';
import 'package:myportofolio_mobile/models/project.dart';

/// Exception thrown when an API request fails.
///
/// [statusCode] adalah kode HTTP, atau 0 bila tidak ada respons sama sekali
/// (tidak ada koneksi / timeout). [message] aman ditampilkan ke pengguna.
class ApiException implements Exception {
  const ApiException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  bool get isUnauthorized => statusCode == 401;

  @override
  String toString() => message;
}

/// HTTP client for the MyPortfolio Django REST Framework backend.
class ApiClient {
  ApiClient({http.Client? client, this.baseUrl = apiBaseUrl})
    : _client = client ?? http.Client();

  static const Duration _timeout = Duration(seconds: 15);

  final http.Client _client;
  final String baseUrl;

  Uri _uri(String path) => Uri.parse('$baseUrl$path');

  // Kunci header berupa string biasa (bukan HttpHeaders dari dart:io)
  // agar klien tetap berjalan di Flutter Web.
  Map<String, String> _jsonHeaders({String? token}) => {
    'Accept': 'application/json',
    'Content-Type': 'application/json; charset=UTF-8',
    if (token != null) 'Authorization': 'Token $token',
  };

  /// GET publik: tidak memerlukan token.
  Future<List<Project>> getProjects() async {
    final response = await _send(
      () => _client.get(
        _uri('/api/v1/projects/'),
        headers: const {'Accept': 'application/json'},
      ),
    );

    return _decodeList(response)
        .map((item) => Project.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  /// POST terautentikasi: mengirim `Authorization: Token <key>`.
  Future<Project> createProject(
    Project project, {
    required String token,
  }) async {
    final response = await _send(
      () => _client.post(
        _uri('/api/v1/projects/'),
        headers: _jsonHeaders(token: token),
        body: jsonEncode(project.toJson()),
      ),
    );

    return Project.fromJson(_decodeJson(response) as Map<String, dynamic>);
  }

  /// GET publik: tidak memerlukan token.
  Future<List<Experience>> getExperiences() async {
    final response = await _send(
      () => _client.get(
        _uri('/api/v1/experience/'),
        headers: const {'Accept': 'application/json'},
      ),
    );

    return _decodeList(response)
        .map((item) => Experience.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  /// POST terautentikasi: mengirim `Authorization: Token <key>`.
  Future<Experience> createExperience(
    Experience experience, {
    required String token,
  }) async {
    final response = await _send(
      () => _client.post(
        _uri('/api/v1/experience/'),
        headers: _jsonHeaders(token: token),
        body: jsonEncode(experience.toJson()),
      ),
    );

    return Experience.fromJson(_decodeJson(response) as Map<String, dynamic>);
  }

  Future<String> obtainToken(String username, String password) async {
    try {
      final response = await _send(
        () => _client.post(
          _uri('/api/v1/auth/token/'),
          headers: _jsonHeaders(),
          body: jsonEncode({'username': username, 'password': password}),
        ),
      );

      final decoded = _decodeJson(response) as Map<String, dynamic>;
      return decoded['token'] as String;
    } on ApiException catch (e) {
      // obtain_auth_token membalas 400 untuk kredensial yang salah.
      if (e.statusCode == 400) {
        throw const ApiException(400, 'Username atau password salah.');
      }
      rethrow;
    }
  }

  Future<void> logout({required String token}) async {
    await _send(
      () => _client.post(
        _uri('/api/v1/auth/logout/'),
        headers: _jsonHeaders(token: token),
      ),
    );
  }

  void dispose() {
    _client.close();
  }

  /// Server DRF mengirim JSON tanpa charset, sehingga `response.body` bisa
  /// salah decode (mis. "·" menjadi "Â·"). Paksa UTF-8 dari bodyBytes.
  dynamic _decodeJson(http.Response response) =>
      jsonDecode(utf8.decode(response.bodyBytes));

  /// DRF mengembalikan List langsung, atau {"results": [...]} jika
  /// pagination diaktifkan.
  List<dynamic> _decodeList(http.Response response) {
    final decoded = _decodeJson(response);
    return decoded is Map<String, dynamic>
        ? decoded['results'] as List<dynamic>
        : decoded as List<dynamic>;
  }

  /// Menjalankan request, lalu melempar [ApiException] (bukan mengembalikan
  /// null) untuk kegagalan jaringan maupun respons non-2xx.
  Future<http.Response> _send(Future<http.Response> Function() request) async {
    final http.Response response;
    try {
      response = await request().timeout(_timeout);
    } on TimeoutException {
      throw const ApiException(0, 'Server tidak merespons. Coba lagi nanti.');
    } on http.ClientException {
      throw const ApiException(
        0,
        'Tidak dapat terhubung ke server. Periksa koneksi dan API_BASE_URL.',
      );
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return response;
    }
    throw ApiException(response.statusCode, _messageFor(response));
  }

  /// Memetakan status code ke pesan ramah pengguna, tanpa membocorkan
  /// body mentah (misalnya halaman error HTML saat DEBUG=True).
  String _messageFor(http.Response response) {
    return switch (response.statusCode) {
      400 =>
        _validationMessage(response) ??
            'Permintaan tidak valid. Periksa kembali data yang dikirim.',
      401 => 'Sesi tidak valid atau telah berakhir. Silakan login kembali.',
      403 => 'Kamu tidak memiliki izin untuk melakukan aksi ini.',
      404 => 'Data tidak ditemukan.',
      >= 500 => 'Terjadi kesalahan pada server (${response.statusCode}).',
      _ => 'Permintaan gagal (${response.statusCode}).',
    };
  }

  /// Merangkum error validasi DRF, misalnya {"title": ["This field is required."]}.
  String? _validationMessage(http.Response response) {
    try {
      final decoded = _decodeJson(response);
      if (decoded is! Map<String, dynamic> || decoded.isEmpty) return null;

      return decoded.entries
          .map((entry) {
            final value = entry.value;
            final text = value is List ? value.join(', ') : '$value';
            return '${entry.key}: $text';
          })
          .join('\n');
    } on FormatException {
      return null;
    }
  }
}
