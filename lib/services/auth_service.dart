import 'dart:async';
import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:local_auth/local_auth.dart';
import 'api_client.dart';
import 'tapcode_service.dart';

class AuthService extends ChangeNotifier {
  static const _storage = FlutterSecureStorage();
  static const _accessKey = 'numelixa_mobile_access_token';
  final ApiClient _api = ApiClient();
  String? _accessToken;
  bool _ready = false;
  bool _validating = false;
  bool _biometricEnabled = false;
  bool _biometricLocked = false;
  bool _welcomePending = false;
  Map<String, dynamic>? _user;

  bool get isReady => _ready;
  bool get isSignedIn => _accessToken != null && _accessToken!.isNotEmpty;
  bool get isValidating => _validating;
  bool get biometricEnabled => _biometricEnabled;
  bool get biometricLocked => _biometricLocked;
  String? get accessToken => _accessToken;
  Map<String, dynamic>? get user => _user;
  bool get needsEmailVerification => isSignedIn && _user != null && _user!.containsKey('verified_at') && _user!['verified_at'] == null;
  bool consumeWelcomeMessage() { final value = _welcomePending; _welcomePending = false; return value; }

  Future<void> restore() async {
    if (_ready) return;
    _accessToken = await _storage.read(key: _accessKey);
    if (_accessToken != null && _accessToken!.isNotEmpty) {
      try {
        final response = await _api.get('/api/me', accessToken: _accessToken);
        final user = response['user'];
        if (user is Map<String, dynamic>) {
          _user = user;
        } else {
          await _clearTokens();
        }
      } on ApiException catch (error) {
        if (error.statusCode == 401 || error.statusCode == 403) {
          await _clearTokens();
        }
      }
    }
    // If Android recreated the process while the browser was open, finish
    // the one-time Google callback ticket from the initial deep link.
    try {
      final initialUri = await AppLinks().getInitialLink();
      if (initialUri != null &&
          initialUri.scheme == 'com.numelixa.app' &&
          initialUri.host == 'auth' &&
          initialUri.path == '/callback') {
        final ticket = (initialUri.queryParameters['ticket'] ?? '').trim();
        if (ticket.isNotEmpty) {
          final complete = await _api.post('/api/auth/google/native/complete', body: {'ticket': ticket});
          final token = (complete['accessToken'] ?? '').toString();
          if (token.isNotEmpty) await _saveSession(token, complete['user'], welcome: complete['welcome'] == true);
        }
      }
    } catch (_) {
      // Do not log one-time callback tickets or authentication response details.
    }
    await _applyCachedAvatar();
    _biometricEnabled = (await _storage.read(key: 'numelixa_biometric_lock')) == 'true';
    _biometricLocked = _biometricEnabled && isSignedIn;
    _ready = true;
    notifyListeners();
  }

  Future<bool> enableBiometricLock() async {
    final auth = LocalAuthentication();
    final supported = await auth.isDeviceSupported();
    final canCheck = await auth.canCheckBiometrics;
    if (!supported || !canCheck) {
      throw const ApiException('This device does not have an available fingerprint or face unlock method.');
    }
    final success = await auth.authenticate(
      localizedReason: 'Confirm your identity to protect your Numelixa account',
      options: const AuthenticationOptions(biometricOnly: true, stickyAuth: true),
    );
    if (!success) return false;
    await _storage.write(key: 'numelixa_biometric_lock', value: 'true');
    _biometricEnabled = true;
    _biometricLocked = false;
    notifyListeners();
    return true;
  }

  Future<void> disableBiometricLock() async {
    await _storage.delete(key: 'numelixa_biometric_lock');
    _biometricEnabled = false;
    _biometricLocked = false;
    notifyListeners();
  }

  Future<bool> unlockBiometrics() async {
    if (!_biometricEnabled || !isSignedIn) {
      _biometricLocked = false;
      notifyListeners();
      return true;
    }
    final success = await LocalAuthentication().authenticate(
      localizedReason: 'Unlock Numelixa',
      options: const AuthenticationOptions(biometricOnly: false, stickyAuth: true),
    );
    if (success) {
      _biometricLocked = false;
      notifyListeners();
    }
    return success;
  }

  void lockBiometrics() {
    if (_biometricEnabled && isSignedIn && !_biometricLocked) {
      _biometricLocked = true;
      notifyListeners();
    }
  }

  Future<void> requestPhoneCode({required String phone, String? name, required bool signup}) async {
    await _api.post('/api/auth/phone/request', body: {
      'phone': phone.trim(),
      if (name != null && name.trim().isNotEmpty) 'name': name.trim(),
      'purpose': signup ? 'signup' : 'login',
    });
  }

  Future<Map<String, dynamic>> verifyPhoneCode({required String phone, required String code, String? name}) async {
    _validating = true;
    notifyListeners();
    try {
      final response = await _api.post('/api/auth/phone/verify', body: {
        'phone': phone.trim(),
        'code': code.trim(),
        if (name != null && name.trim().isNotEmpty) 'name': name.trim(),
      });
      final token = (response['accessToken'] ?? '').toString();
      if (token.isEmpty) throw const ApiException('The server did not issue a secure mobile session. Please try again.');
      await _saveSession(token, response['user']);
      return response;
    } finally {
      _validating = false;
      notifyListeners();
    }
  }

  Future<Map<String, dynamic>> signInWithEmail({
    required String email,
    required String password,
  }) async {
    _validating = true;
    notifyListeners();
    try {
      final response = await _api.post('/api/auth/login', body: {
        'email': email.trim().toLowerCase(),
        'password': password,
      });
      final token = (response['accessToken'] ?? '').toString();
      if (token.isEmpty) {
        throw const ApiException('The server did not issue a mobile session. Please try again.');
      }
      await _saveSession(token, response['user']);
      return response;
    } finally {
      _validating = false;
      notifyListeners();
    }
  }

  Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
  }) async {
    _validating = true;
    notifyListeners();
    try {
      final response = await _api.post('/api/auth/signup', body: {
        'name': name.trim(),
        'email': email.trim().toLowerCase(),
        'password': password,
      });
      final token = (response['accessToken'] ?? '').toString();
      if (token.isEmpty) {
        throw const ApiException('The server did not issue a mobile session. Please try again.');
      }
      await _saveSession(token, response['user']);
      return response;
    } finally {
      _validating = false;
      notifyListeners();
    }
  }

  Future<void> signInWithGoogle() async {
    _validating = true;
    notifyListeners();
    try {
      // Native Android account chooser: no external browser is opened.
      final google = GoogleSignIn(
        scopes: const ['email', 'profile', 'openid'],
        serverClientId: (await _api.get('/api/auth/google/config'))['clientId']?.toString(),
      );
      await google.signOut();
      final account = await google.signIn();
      if (account == null) {
        throw const ApiException('Google sign-in was cancelled. Choose an account to continue.');
      }
      final authentication = await account.authentication;
      final idToken = (authentication.idToken ?? '').trim();
      if (idToken.isEmpty) {
        throw const ApiException('Google did not return an ID token. Check the Android OAuth client ID and SHA-1/SHA-256 fingerprints in Firebase/Google Cloud.');
      }
      final ticketResponse = await _api.post(
        '/api/auth/google/native/credential',
        body: {'credential': idToken},
      );
      final ticket = (ticketResponse['ticket'] ?? '').toString().trim();
      if (ticket.isEmpty) {
        throw const ApiException('Google verified the account but did not issue a sign-in ticket.');
      }
      final complete = await _api.post(
        '/api/auth/google/native/complete',
        body: {'ticket': ticket},
      );
      final token = (complete['accessToken'] ?? '').toString();
      if (token.isEmpty) {
        throw const ApiException('The server did not issue a mobile session. Please try again.');
      }
      await _saveSession(token, complete['user'], welcome: complete['welcome'] == true);
    } finally {
      _validating = false;
      notifyListeners();
    }
  }

  Future<void> _applyCachedAvatar() async {
    final id = (_user?['id'] ?? '').toString();
    if (id.isEmpty) return;
    try {
      final cached = await _storage.read(key: 'numelixa_profile_avatar_$id');
      if (cached != null && cached.startsWith('data:image/')) {
        _user = {...(_user ?? const <String, dynamic>{}), 'avatarDataUrl': cached, 'avatarUrl': cached};
      }
    } catch (_) {
      // A cached avatar is a convenience; server data remains authoritative if local storage fails.
    }
  }

  void updateUserFields(Map<String, dynamic> fields) {
    _user = {...(_user ?? const <String, dynamic>{}), ...fields};
    notifyListeners();
  }

  Future<void> uploadProfilePhoto(String dataUrl) async {
    final result = await _api.put('/api/mobile/profile/avatar',
        accessToken: _accessToken, body: {'avatar': dataUrl});
    final avatar = (result['avatarUrl'] ?? dataUrl).toString();
    final id = (_user?['id'] ?? '').toString();
    if (id.isNotEmpty) {
      await _storage.write(key: 'numelixa_profile_avatar_$id', value: avatar);
    }
    updateUserFields({'avatarDataUrl': avatar, 'avatarUrl': avatar});
  }

  Future<Map<String, dynamic>> listDevices() =>
      _api.get('/api/mobile/devices', accessToken: _accessToken);

  Future<void> removeDevice(String deviceId, {String? sessionId}) async {
    await _api.delete('/api/mobile/devices', accessToken: _accessToken,
        body: {'deviceId': deviceId, 'sessionId': sessionId});
  }

  Future<void> requestPasswordChangeCode() async {
    await _api.post('/api/mobile/security/password/start', accessToken: _accessToken);
  }

  Future<void> confirmPasswordChange({
    required String code,
    required String newPassword,
  }) async {
    await _api.post('/api/mobile/security/password/confirm',
        accessToken: _accessToken,
        body: {'code': code.trim(), 'newPassword': newPassword});
  }

  Future<bool> verifyEmailCode(String code) async {
    final result = await _api.post('/api/auth/verification/confirm',
        accessToken: _accessToken, body: {'code': code.trim()});
    if (result['verified'] != true) return false;
    final current = await _api.get('/api/me', accessToken: _accessToken);
    final user = current['user'];
    if (user is Map<String, dynamic>) _user = user;
    notifyListeners();
    return true;
  }

  Future<void> resendVerificationCode() async {
    await _api.post('/api/auth/verification/start',
        accessToken: _accessToken, body: {'resend': true});
  }

  Future<void> _saveSession(String token, dynamic user, {bool welcome = false}) async {
    await _storage.write(key: _accessKey, value: token);
    _accessToken = token;
    _welcomePending = welcome;
    if (user is Map<String, dynamic>) {
      _user = Map<String, dynamic>.from(user);
    } else {
      final response = await _api.get('/api/me', accessToken: token);
      if (response['user'] is Map<String, dynamic>) {
        _user = Map<String, dynamic>.from(response['user']);
      }
    }
    await _applyCachedAvatar();
    _ready = true;
  }

  /// Legacy API-key sign-in remains available for existing developer accounts.
  Future<void> signInWithApiKey(String key) async {
    final candidate = key.trim();
    if (!candidate.startsWith('nx_live_')) {
      throw const ApiException('Enter a valid Numelixa API key.');
    }
    _validating = true;
    notifyListeners();
    try {
      final response = await _api.get('/api/me', accessToken: candidate);
      final user = response['user'];
      if (user is! Map<String, dynamic> || user['id'] == null) {
        throw const ApiException('The server did not return an authenticated account.');
      }
      await _saveSession(candidate, user);
    } finally {
      _validating = false;
      notifyListeners();
    }
  }

  Future<void> _clearTokens() async {
    try { await TapCodeService.instance.clearAll(); } catch (_) {}
    await _storage.delete(key: _accessKey);
    _accessToken = null;
    _user = null;
  }

  Future<void> logout() async {
    try {
      if (isSignedIn) await _api.post('/api/auth/logout', accessToken: _accessToken);
    } catch (_) {}
    await _clearTokens();
    notifyListeners();
  }
}
