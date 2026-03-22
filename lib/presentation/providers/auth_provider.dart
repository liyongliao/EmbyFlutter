// ============================================================
// Auth State Provider
// ============================================================
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'server_provider.dart';

const _storage = FlutterSecureStorage(
  aOptions: AndroidOptions(encryptedSharedPreferences: true),
);

String _tokenKey(String serverId) => 'token_$serverId';

// Access token for active server
final accessTokenProvider = StateProvider<String?>((ref) => null);

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier(this._ref) : super(const AuthState.initial()) {
    _loadToken();
  }

  final Ref _ref;

  Future<void> _loadToken() async {
    final server = _ref.read(activeServerProvider);
    if (server == null) return;
    final token = await _storage.read(key: _tokenKey(server.id));
    if (token != null) {
      _ref.read(accessTokenProvider.notifier).state = token;
      state = AuthState.authenticated(token: token);
    }
  }

  Future<void> saveToken(String serverId, String token) async {
    await _storage.write(key: _tokenKey(serverId), value: token);
    _ref.read(accessTokenProvider.notifier).state = token;
    state = AuthState.authenticated(token: token);
  }

  Future<void> logout(String serverId) async {
    await _storage.delete(key: _tokenKey(serverId));
    _ref.read(accessTokenProvider.notifier).state = null;
    state = const AuthState.initial();
  }

  Future<String?> getTokenForServer(String serverId) async {
    return _storage.read(key: _tokenKey(serverId));
  }
}

class AuthState {
  final bool isAuthenticated;
  final String? token;
  final String? error;

  const AuthState._({
    required this.isAuthenticated,
    this.token,
    this.error,
  });

  const AuthState.initial() : this._(isAuthenticated: false);

  const AuthState.authenticated({required String token})
      : this._(isAuthenticated: true, token: token);

  const AuthState.error(String error)
      : this._(isAuthenticated: false, error: error);
}

final authNotifierProvider =
    StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref);
});
