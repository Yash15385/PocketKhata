import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_settings.dart';

/// Abstraction for secret key-value persistence (PIN/password salt & hash).
abstract class SecretStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

/// Default secure storage backed by Android Keystore (`flutter_secure_storage`),
/// with a `SharedPreferences` fallback if keystore is unavailable in a test/desktop host.
class SecureKeyStore implements SecretStore {
  SecureKeyStore({
    FlutterSecureStorage? secureStorage,
    Future<SharedPreferences>? prefsFuture,
  })  : _secureStorage = secureStorage ?? const FlutterSecureStorage(),
        _prefsFuture = prefsFuture ?? SharedPreferences.getInstance();

  final FlutterSecureStorage _secureStorage;
  final Future<SharedPreferences> _prefsFuture;

  @override
  Future<String?> read(String key) async {
    try {
      final value = await _secureStorage.read(key: key);
      if (value != null) return value;
    } catch (_) {
      // Fallback to SharedPreferences on unsupported hosts.
    }
    final prefs = await _prefsFuture;
    return prefs.getString('sec_fallback_$key');
  }

  @override
  Future<void> write(String key, String value) async {
    try {
      await _secureStorage.write(key: key, value: value);
      return;
    } catch (_) {
      // Fallback to SharedPreferences on unsupported hosts.
    }
    final prefs = await _prefsFuture;
    await prefs.setString('sec_fallback_$key', value);
  }

  @override
  Future<void> delete(String key) async {
    try {
      await _secureStorage.delete(key: key);
    } catch (_) {}
    final prefs = await _prefsFuture;
    await prefs.remove('sec_fallback_$key');
  }
}

/// In-memory secret store for deterministic unit & widget testing.
class MemorySecretStore implements SecretStore {
  final Map<String, String> _data = {};

  @override
  Future<String?> read(String key) async => _data[key];

  @override
  Future<void> write(String key, String value) async => _data[key] = value;

  @override
  Future<void> delete(String key) async => _data.remove(key);
}

/// Abstraction over `local_auth` for biometric hardware capability & prompting.
abstract class BiometricAdapter {
  Future<bool> isBiometricAvailable();
  Future<bool> authenticate({required String reason});
}

class DeviceBiometricAdapter implements BiometricAdapter {
  DeviceBiometricAdapter([LocalAuthentication? auth])
      : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  @override
  Future<bool> isBiometricAvailable() async {
    try {
      final canCheck = await _auth.canCheckBiometrics;
      final isSupported = await _auth.isDeviceSupported();
      if (!canCheck || !isSupported) return false;
      final enrolled = await _auth.getAvailableBiometrics();
      return enrolled.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> authenticate({required String reason}) async {
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
        ),
      );
    } catch (_) {
      return false;
    }
  }
}

/// Manages 100% offline PIN/password hashing, onboarding state, preferences, and biometrics.
class SecurityService {
  SecurityService({
    SecretStore? secretStore,
    BiometricAdapter? biometricAdapter,
    this.prefsOverride,
  })  : _secretStore = secretStore ?? SecureKeyStore(),
        _biometricAdapter = biometricAdapter ?? DeviceBiometricAdapter();

  static const String _keySecretHash = 'khata_secret_hash';
  static const String _keySecretSalt = 'khata_secret_salt';
  static const String _keyAuthEnabled = 'khata_auth_enabled';
  static const String _keyAuthMode = 'khata_auth_mode';
  static const String _keyBiometricEnabled = 'khata_biometric_enabled';
  static const String _keyOnboardingDone = 'khata_onboarding_done';
  static const String _keyNightLedger = 'khata_night_ledger';
  static const String _keyDailyBudget = 'khata_daily_budget';
  static const String _keyTreasureHash = 'khata_treasure_hash';
  static const String _keyTreasureSalt = 'khata_treasure_salt';
  static const String _keyTreasureEnabled = 'khata_treasure_enabled';
  static const String _keyTreasureMode = 'khata_treasure_mode';

  final SecretStore _secretStore;
  final BiometricAdapter _biometricAdapter;
  final SharedPreferences? prefsOverride;

  Future<SharedPreferences> get _prefs async =>
      prefsOverride ?? SharedPreferences.getInstance();

  Future<bool> isOnboardingCompleted() async {
    final p = await _prefs;
    return p.getBool(_keyOnboardingDone) ?? false;
  }

  Future<bool> isAuthEnabled() async {
    final p = await _prefs;
    return p.getBool(_keyAuthEnabled) ?? false;
  }

  Future<AuthMode> getAuthMode() async {
    final p = await _prefs;
    return AuthMode.fromStorage(p.getString(_keyAuthMode));
  }

  Future<bool> isBiometricEnabled() async {
    final p = await _prefs;
    return p.getBool(_keyBiometricEnabled) ?? false;
  }

  Future<bool> isNightLedger() async {
    final p = await _prefs;
    return p.getBool(_keyNightLedger) ?? false;
  }

  Future<void> setNightLedger(bool enabled) async {
    final p = await _prefs;
    await p.setBool(_keyNightLedger, enabled);
  }

  Future<double?> getDailyBudgetLimit() async {
    final p = await _prefs;
    final val = p.getDouble(_keyDailyBudget);
    if (val == null || val <= 0) return null;
    return val;
  }

  Future<void> setDailyBudgetLimit(double? limit) async {
    final p = await _prefs;
    if (limit == null || limit <= 0) {
      await p.remove(_keyDailyBudget);
    } else {
      await p.setDouble(_keyDailyBudget, limit);
    }
  }

  Future<bool> hasStoredSecret() async {
    final hash = await _secretStore.read(_keySecretHash);
    final salt = await _secretStore.read(_keySecretSalt);
    return hash != null && hash.isNotEmpty && salt != null && salt.isNotEmpty;
  }

  /// Configures a new PIN or password with a fresh 128-bit cryptographic salt.
  Future<void> setSecret(String secret, {required AuthMode mode}) async {
    await _saveCredential(
      secret: secret,
      mode: mode,
      saltKey: _keySecretSalt,
      hashKey: _keySecretHash,
    );
    final p = await _prefs;
    await p.setBool(_keyAuthEnabled, true);
    await p.setString(_keyAuthMode, mode.storageValue);
    await p.setBool(_keyOnboardingDone, true);
  }

  /// Verifies the entered PIN or password using constant-time digest comparison.
  Future<bool> verifySecret(String attempt) {
    return _verifyCredential(
      attempt: attempt,
      saltKey: _keySecretSalt,
      hashKey: _keySecretHash,
    );
  }

  Future<bool> isTreasureAuthEnabled() async {
    final p = await _prefs;
    return p.getBool(_keyTreasureEnabled) ?? false;
  }

  Future<AuthMode> getTreasureAuthMode() async {
    final p = await _prefs;
    final stored = p.getString(_keyTreasureMode);
    if (stored == null) return AuthMode.password;
    return AuthMode.fromStorage(stored);
  }

  /// Sets a separate Treasure Vault PIN/password, enforcing it differs from the main app lock.
  Future<void> setTreasureSecret(String secret, {required AuthMode mode}) async {
    final trimmed = secret.trim();
    if (await isAuthEnabled() && await verifySecret(trimmed)) {
      throw ArgumentError(
        'Treasure password must be different from your app lock PIN/password.',
      );
    }
    await _saveCredential(
      secret: trimmed,
      mode: mode,
      saltKey: _keyTreasureSalt,
      hashKey: _keyTreasureHash,
    );
    final p = await _prefs;
    await p.setBool(_keyTreasureEnabled, true);
    await p.setString(_keyTreasureMode, mode.storageValue);
  }

  /// Verifies the separate Treasure Vault password/PIN.
  Future<bool> verifyTreasureSecret(String attempt) {
    return _verifyCredential(
      attempt: attempt,
      saltKey: _keyTreasureSalt,
      hashKey: _keyTreasureHash,
    );
  }

  Future<void> disableTreasureAuth() async {
    await _secretStore.delete(_keyTreasureHash);
    await _secretStore.delete(_keyTreasureSalt);
    final p = await _prefs;
    await p.setBool(_keyTreasureEnabled, false);
  }

  Future<void> _saveCredential({
    required String secret,
    required AuthMode mode,
    required String saltKey,
    required String hashKey,
  }) async {
    final trimmed = secret.trim();
    if (mode == AuthMode.pin4 && !RegExp(r'^\d{4}$').hasMatch(trimmed)) {
      throw ArgumentError('4-digit PIN must be exactly 4 digits.');
    }
    if (mode == AuthMode.password && trimmed.length < 4) {
      throw ArgumentError('Password must be at least 4 characters.');
    }
    final salt = _generateSaltHex(16);
    final digest = _hashSecret(trimmed, salt);
    await _secretStore.write(saltKey, salt);
    await _secretStore.write(hashKey, digest);
  }

  Future<bool> _verifyCredential({
    required String attempt,
    required String saltKey,
    required String hashKey,
  }) async {
    final salt = await _secretStore.read(saltKey);
    final expected = await _secretStore.read(hashKey);
    if (salt == null || expected == null) return false;
    final actual = _hashSecret(attempt.trim(), salt);
    return _constantTimeEquals(actual, expected);
  }

  /// Marks first-time onboarding as complete without enabling a lock.
  Future<void> skipInitialSetup() async {
    final p = await _prefs;
    await p.setBool(_keyAuthEnabled, false);
    await p.setBool(_keyBiometricEnabled, false);
    await p.setBool(_keyOnboardingDone, true);
  }

  /// Disables lock protection and removes the stored secret hash.
  Future<void> disableAuth() async {
    await _secretStore.delete(_keySecretHash);
    await _secretStore.delete(_keySecretSalt);
    final p = await _prefs;
    await p.setBool(_keyAuthEnabled, false);
    await p.setBool(_keyBiometricEnabled, false);
    await p.setBool(_keyOnboardingDone, true);
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    final p = await _prefs;
    await p.setBool(_keyBiometricEnabled, enabled);
  }

  Future<bool> isBiometricAvailable() => _biometricAdapter.isBiometricAvailable();

  Future<bool> authenticateWithBiometrics() {
    return _biometricAdapter.authenticate(
      reason: 'Unlock your Pocket Khata ledger',
    );
  }

  String _generateSaltHex(int byteCount) {
    final rng = Random.secure();
    final bytes = List<int>.generate(byteCount, (_) => rng.nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  String _hashSecret(String secret, String salt) {
    // Key stretching with 2,500 SHA-256 rounds for strong offline PIN/password protection.
    List<int> bytes = utf8.encode('$salt:$secret');
    for (var i = 0; i < 2500; i++) {
      bytes = sha256.convert(bytes).bytes;
    }
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }
}
