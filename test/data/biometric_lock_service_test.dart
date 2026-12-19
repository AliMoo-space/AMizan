import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';
import 'package:amizan/data/services/biometric_lock_service_impl.dart';

class _FakeLocalAuthentication extends LocalAuthentication {
  bool supported = true;
  bool biometricsHardware = false;
  bool authResult = true;
  Object? errorToThrow;
  Completer<bool>? pendingAuth;
  int authenticateCalls = 0;
  bool? lastBiometricOnly;

  @override
  Future<bool> get canCheckBiometrics async => biometricsHardware;

  @override
  Future<bool> isDeviceSupported() async {
    if (errorToThrow != null) throw errorToThrow!;
    return supported;
  }

  @override
  Future<bool> authenticate({
    required String localizedReason,
    Iterable<dynamic> authMessages = const <dynamic>[],
    bool biometricOnly = false,
    bool sensitiveTransaction = true,
    bool persistAcrossBackgrounding = false,
  }) async {
    authenticateCalls++;
    lastBiometricOnly = biometricOnly;
    if (errorToThrow != null) throw errorToThrow!;
    if (pendingAuth != null) return pendingAuth!.future;
    return authResult;
  }
}

void main() {
  test('isAvailable uses isDeviceSupported rather than canCheckBiometrics',
      () async {
    final fakeAuth = _FakeLocalAuthentication()
      ..biometricsHardware = false
      ..supported = true;
    final service = LocalAuthBiometricLockService(fakeAuth);

    expect(await service.isAvailable(), isTrue);

    fakeAuth
      ..biometricsHardware = true
      ..supported = false;
    expect(await service.isAvailable(), isFalse);
  });

  test('isAvailable and authenticate catch LocalAuthException safely',
      () async {
    final fakeAuth = _FakeLocalAuthentication()
      ..errorToThrow = const LocalAuthException(
        code: LocalAuthExceptionCode.uiUnavailable,
      );
    final service = LocalAuthBiometricLockService(fakeAuth);

    expect(await service.isAvailable(), isFalse);
    expect(await service.authenticate(reason: 'Unlock'), isFalse);
  });

  test('authenticate allows device fallback and ignores concurrent calls',
      () async {
    final completer = Completer<bool>();
    final fakeAuth = _FakeLocalAuthentication()..pendingAuth = completer;
    final service = LocalAuthBiometricLockService(fakeAuth);

    final first = service.authenticate(reason: 'Unlock');
    final second = await service.authenticate(reason: 'Unlock');

    expect(second, isFalse);
    expect(fakeAuth.authenticateCalls, 1);
    expect(fakeAuth.lastBiometricOnly, isFalse);

    completer.complete(true);
    expect(await first, isTrue);
  });
}
