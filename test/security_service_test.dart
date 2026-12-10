import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_khata/data/security_service.dart';
import 'package:pocket_khata/models/app_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeBiometricAdapter implements BiometricAdapter {
  _FakeBiometricAdapter();

  bool available = true;
  bool shouldSucceed = true;

  @override
  Future<bool> authenticate({required String reason}) async => shouldSucceed;

  @override
  Future<bool> isBiometricAvailable() async => available;
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('sets, hashes, verifies, and disables 4-digit PIN offline', () async {
    final service = SecurityService(
      secretStore: MemorySecretStore(),
      biometricAdapter: _FakeBiometricAdapter(),
    );

    expect(await service.isOnboardingCompleted(), isFalse);
    expect(await service.isAuthEnabled(), isFalse);

    await service.setSecret('2580', mode: AuthMode.pin4);

    expect(await service.isOnboardingCompleted(), isTrue);
    expect(await service.isAuthEnabled(), isTrue);
    expect(await service.getAuthMode(), AuthMode.pin4);
    expect(await service.verifySecret('2580'), isTrue);
    expect(await service.verifySecret('0000'), isFalse);

    await service.disableAuth();
    expect(await service.isAuthEnabled(), isFalse);
    expect(await service.hasStoredSecret(), isFalse);
  });

  test('supports alphanumeric password mode and initial skip', () async {
    final service = SecurityService(
      secretStore: MemorySecretStore(),
      biometricAdapter: _FakeBiometricAdapter(),
    );

    await service.skipInitialSetup();
    expect(await service.isOnboardingCompleted(), isTrue);
    expect(await service.isAuthEnabled(), isFalse);

    await service.setSecret('Khata#2026', mode: AuthMode.password);
    expect(await service.isAuthEnabled(), isTrue);
    expect(await service.getAuthMode(), AuthMode.password);
    expect(await service.verifySecret('Khata#2026'), isTrue);
    expect(await service.verifySecret('khata#2026'), isFalse);
  });

  test('validates PIN/password format constraints', () async {
    final service = SecurityService(secretStore: MemorySecretStore());

    expect(
      () => service.setSecret('12a4', mode: AuthMode.pin4),
      throwsArgumentError,
    );
    expect(
      () => service.setSecret('abc', mode: AuthMode.password),
      throwsArgumentError,
    );
  });

  test('enforces separate Treasure password different from main app lock',
      () async {
    final service = SecurityService(secretStore: MemorySecretStore());
    await service.setSecret('1234', mode: AuthMode.pin4);

    // Reusing the main app lock PIN for Treasure must be rejected
    await expectLater(
      service.setTreasureSecret('1234', mode: AuthMode.pin4),
      throwsArgumentError,
    );

    await service.setTreasureSecret('gold99', mode: AuthMode.password);
    expect(await service.isTreasureAuthEnabled(), isTrue);
    expect(await service.getTreasureAuthMode(), AuthMode.password);
    expect(await service.verifyTreasureSecret('gold99'), isTrue);
    expect(await service.verifyTreasureSecret('1234'), isFalse);
    // Main app lock remains intact
    expect(await service.verifySecret('1234'), isTrue);
  });
}
