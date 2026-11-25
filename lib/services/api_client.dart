import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:myportofolio_mobile/models/project.dart';

class ApiClient {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000',
  );

  final http.Client _client;

  ApiClient({http.Client? client}) : _client = client ?? http.Client();

  Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };

  Map<String, String> _authHeaders(String token) => {
    ..._headers,
    'Authorization': 'Token $token',
  };

  Uri _uri(String path) => Uri.parse('$baseUrl$path');

  Future<String> login(String username, String password) async {
    final response = await _client.post(
      _uri('/api/v1/auth/token/'),
      headers: _headers,
      body: jsonEncode({'username': username, 'password': password}),
    );

    if (response.statusCode != 200) {
      throw ApiException('Login gagal: ${response.body}', response.statusCode);
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    return data['token'] as String;
  }

  Future<List<Project>> getProjects() async {
    final response = await _client.get(
      _uri('/api/v1/projects/'),
      headers: _headers,
    );

    if (response.statusCode != 200) {
      throw ApiException(
        'Gagal mengambil proyek: ${response.body}',
        response.statusCode,
      );
    }

    final decoded = jsonDecode(response.body);
    final List<dynamic> data = decoded is List
        ? decoded
        : decoded['results'] as List<dynamic>;

    return data
        .map((item) => Project.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<Project> createProject(Project project, String token) async {
    final response = await _client.post(
      _uri('/api/v1/projects/'),
      headers: _authHeaders(token),
      body: jsonEncode({
        'title': project.title,
        'meta': project.meta,
        'description': project.description,
        'tags': project.tags,
        'order': project.order,
        'project_url': project.projectUrl,
        'project_image_url': project.projectImageUrl,
      }),
    );

    if (response.statusCode != 201 && response.statusCode != 200) {
      throw ApiException(
        'Gagal menambahkan proyek: ${response.body}',
        response.statusCode,
      );
    }

    return Project.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }

  Future<void> logout(String token) async {
    final response = await _client.post(
      _uri('/api/v1/auth/logout/'),
      headers: _authHeaders(token),
    );

    if (response.statusCode != 200 && response.statusCode != 204) {
      throw ApiException('Logout gagal: ${response.body}', response.statusCode);
    }
  }

  void dispose() {
    _client.close();
  }
}

class ApiException implements Exception {
  final String message;
  final int statusCode;

  ApiException(this.message, this.statusCode);

  @override
  String toString() => message;
}
