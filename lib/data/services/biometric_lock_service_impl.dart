import 'package:local_auth/local_auth.dart';

import '../../domain/services/biometric_lock_service.dart';

/// `local_auth` implementation of [BiometricLockService].
///
/// Device PIN/pattern is allowed as a fallback
/// (`biometricOnly: false`), so a user whose biometrics change is
/// not locked out of their own data. Every platform error (including
/// "no plugin on this platform") is reported as `false`.
class LocalAuthBiometricLockService implements BiometricLockService {
  LocalAuthBiometricLockService([LocalAuthentication? auth])
      : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;
  bool _authenticating = false;

  @override
  Future<bool> isAvailable() async {
    try {
      // Fix: Check isDeviceSupported() so availability matches biometric +
      // device credential fallback (biometricOnly: false) on Android and iOS.
      return await _auth.isDeviceSupported();
    } on Exception {
      return false;
    }
  }

  @override
  Future<bool> authenticate({required String reason}) async {
    if (_authenticating) return false;
    _authenticating = true;
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        biometricOnly: false,
      );
    } on Exception {
      return false;
    } finally {
      _authenticating = false;
    }
  }
}
