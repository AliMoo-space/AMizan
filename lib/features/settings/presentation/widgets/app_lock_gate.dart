import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_expense_tracker/l10n/app_localizations.dart';

import '../../../../core/di/injection.dart';
import '../../../../domain/services/biometric_lock_service.dart';
import '../cubit/settings_cubit.dart';
import '../cubit/settings_state.dart';

/// Wraps the app shell with the optional biometric lock.
///
/// When the lock is enabled in Settings, the system authentication
/// prompt appears once per launch before any content is shown. The
/// prompt allows device PIN/pattern as a fallback, so a user whose
/// biometrics change is never locked out of their own data. When the
/// lock is disabled (the default) the child is shown immediately —
/// including in widget tests, where no authentication exists.
class AppLockGate extends StatefulWidget {
  const AppLockGate({required this.child, super.key});

  final Widget child;

  @override
  State<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends State<AppLockGate> {
  bool _unlocked = false;
  bool _authRequested = false;

  /// True once a loaded settings state with the lock off has been
  /// seen in this session. It distinguishes "the lock was just
  /// enabled now" (the user already authenticated to enable it, so
  /// no prompt until the next launch) from "the app launched with
  /// the lock on" (prompt immediately).
  bool _seenLoadedUnlocked = false;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SettingsCubit, SettingsState>(
      builder: (BuildContext context, SettingsState state) {
        final loaded = !state.isLoading;
        final lockEnabled = loaded && state.settings.biometricLockEnabled;
        if (loaded && !lockEnabled) {
          _seenLoadedUnlocked = true;
          return widget.child;
        }
        if (!lockEnabled) return widget.child; // Still loading.
        if (_seenLoadedUnlocked && !_unlocked) {
          // Enabled during this session, after authenticating to
          // enable it — already proven, no prompt until next launch.
          _unlocked = true;
          return widget.child;
        }
        if (_unlocked) return widget.child;
        if (!_authRequested) {
          _authRequested = true;
          WidgetsBinding.instance.addPostFrameCallback(
            (_) => _authenticate(),
          );
        }
        return _LockedScreen(onRetry: _authenticate);
      },
    );
  }

  Future<void> _authenticate() async {
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    final ok = await getIt<BiometricLockService>().authenticate(
      reason: l10n?.appLockReason ?? 'Unlock the app',
    );
    if (ok && mounted) {
      setState(() => _unlocked = true);
    }
  }
}

class _LockedScreen extends StatelessWidget {
  const _LockedScreen({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Icon(
                Icons.fingerprint,
                size: 64,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: 24),
              Text(
                l10n.appLockTitle,
                style: theme.textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                l10n.appLockBody,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: onRetry,
                child: Text(l10n.appLockRetry),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
