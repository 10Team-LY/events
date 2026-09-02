import 'package:flutter/foundation.dart';

import '../data/services/auth_service.dart';
import '../domain/user.dart';

enum AuthStatus { initial, loading, authenticated, unauthenticated, error }

class AuthProvider extends ChangeNotifier {
  final AuthService _authService;

  AuthStatus _status = AuthStatus.initial;
  User? _user;
  AuthError? _authError;
  bool _isSubmitting = false;

  AuthStatus get status => _status;
  User? get user => _user;
  AuthError? get authError => _authError;
  String? get errorMessage => _authError?.debugLabel;
  bool get isAuthenticated => _user != null;
  bool get isLoading => _status == AuthStatus.loading;
  bool get isSubmitting => _isSubmitting;

  AuthProvider({AuthService? authService})
    : _authService = authService ?? AuthService();

  Future<void> login({
    required String username,
    required String password,
  }) async {
    if (_isSubmitting) return;

    _isSubmitting = true;
    _status = AuthStatus.loading;
    _authError = null;
    notifyListeners();

    try {
      final user = await _authService.login(username, password);
      _user = user;
      _status = AuthStatus.authenticated;
    } on AuthError catch (e) {
      _status = AuthStatus.error;
      _authError = e;
      _user = null;
    } catch (e) {
      _status = AuthStatus.error;
      _authError = AuthError.serverError;
      _user = null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    await _authService.logout();
    _user = null;
    _authError = null;
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  void clearError() {
    _authError = null;
    notifyListeners();
  }
}
