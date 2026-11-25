import 'package:flutter/foundation.dart';
import 'package:myportofolio_mobile/services/api_client.dart';

class AuthState extends ChangeNotifier {
  final ApiClient apiClient;

  String? _token;

  AuthState({required this.apiClient});

  String? get token => _token;

  bool get isLoggedIn => _token != null;

  Future<void> login(String username, String password) async {
    final receivedToken = await apiClient.login(username, password);

    _token = receivedToken;
    notifyListeners();
  }

  Future<void> logout() async {
    final currentToken = _token;

    if (currentToken == null) return;

    try {
      await apiClient.logout(currentToken);
    } finally {
      _token = null;
      notifyListeners();
    }
  }
}
