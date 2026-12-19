import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:amizan/l10n/app_localizations.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/di/injection.dart';
import '../../../../domain/services/biometric_lock_service.dart';
import '../cubit/settings_cubit.dart';
import '../cubit/settings_state.dart';

/// Wraps the root app navigator with the optional biometric / device lock.
///
/// When the lock is enabled in Settings:
/// - No app content is rendered while settings are still loading.
/// - Cold launch requires authentication before mounting app content.
/// - Returning from the background re-locks the app and prompts again while
///   keeping the underlying navigation stack intact in an [Offstage] subtree.
/// - While the app is transiently inactive (e.g. App Switcher), a privacy
///   curtain hides sensitive balances without forcing re-authentication unless
///   the app actually pauses.
class AppLockGate extends StatefulWidget {
  const AppLockGate({required this.child, super.key});

  final Widget child;

  @override
  State<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends State<AppLockGate> with WidgetsBindingObserver {
  bool _hasUnlockedOnce = false;
  bool _unlocked = false;
  bool _obscured = false;
  bool _isAuthenticating = false;
  bool _initialAuthScheduled = false;
  bool _needsAuthOnResume = false;
  bool _lockEnabled = false;
  bool _authUnavailable = false;
  AppLifecycleState? _lastLifecycleState;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _lastLifecycleState =
        WidgetsBinding.instance.lifecycleState ?? AppLifecycleState.resumed;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final previous = _lastLifecycleState;
    _lastLifecycleState = state;
    if (!_lockEnabled) return;

    switch (state) {
      case AppLifecycleState.inactive:
        if (previous == AppLifecycleState.resumed &&
            _unlocked &&
            !_isAuthenticating &&
            !_obscured) {
          setState(() => _obscured = true);
        }
      case AppLifecycleState.paused:
        // Fix: Re-lock when backgrounded (ignoring lifecycle transitions caused
        // by an active system biometric or device credential prompt).
        if (!_isAuthenticating) {
          FocusManager.instance.primaryFocus?.unfocus();
          if (_unlocked || _obscured || !_needsAuthOnResume) {
            setState(() {
              _unlocked = false;
              _obscured = false;
              _needsAuthOnResume = true;
            });
          }
        }
      case AppLifecycleState.resumed:
        if (_obscured) {
          setState(() => _obscured = false);
        }
        if (!_unlocked && _needsAuthOnResume && !_isAuthenticating) {
          _needsAuthOnResume = false;
          _authenticate();
        }
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SettingsCubit, SettingsState>(
      builder: (BuildContext context, SettingsState state) {
        if (state.isLoading) {
          return const _LockCurtain();
        }

        final lockEnabled = state.settings.biometricLockEnabled;
        _lockEnabled = lockEnabled;

        if (!lockEnabled) {
          _hasUnlockedOnce = true;
          _unlocked = true;
          _obscured = false;
          _needsAuthOnResume = false;
          _authUnavailable = false;
          return _buildAppWithOverlay(
            showLockScreen: false,
            showCurtain: false,
          );
        }

        if (!_hasUnlockedOnce && !_unlocked) {
          if (!_initialAuthScheduled) {
            _initialAuthScheduled = true;
            WidgetsBinding.instance.addPostFrameCallback(
              (_) => _authenticate(),
            );
          }
          return _LockedScreen(
            isAuthenticating: _isAuthenticating,
            authUnavailable: _authUnavailable,
            onRetry: _authenticate,
          );
        }

        return _buildAppWithOverlay(
          showLockScreen: !_unlocked,
          showCurtain: _unlocked && _obscured,
        );
      },
    );
  }

  Widget _buildAppWithOverlay({
    required bool showLockScreen,
    required bool showCurtain,
  }) {
    final hideChild = showLockScreen || showCurtain;
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        Offstage(
          offstage: hideChild,
          child: widget.child,
        ),
        if (showLockScreen)
          _LockedScreen(
            isAuthenticating: _isAuthenticating,
            authUnavailable: _authUnavailable,
            onRetry: _authenticate,
          )
        else if (showCurtain)
          const _LockCurtain(),
      ],
    );
  }

  Future<void> _authenticate() async {
    if (!mounted || _isAuthenticating) return;
    final l10n = AppLocalizations.of(context);
    setState(() {
      _isAuthenticating = true;
      _authUnavailable = false;
    });
    try {
      final service = getIt<BiometricLockService>();
      if (!await service.isAvailable()) {
        if (mounted) {
          setState(() => _authUnavailable = true);
        }
        return;
      }
      final ok = await service.authenticate(
        reason: l10n?.appLockReason ?? 'Unlock the app',
      );
      if (ok && mounted) {
        setState(() {
          _unlocked = true;
          _hasUnlockedOnce = true;
          _obscured = false;
          _needsAuthOnResume = false;
          _authUnavailable = false;
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isAuthenticating = false);
      } else {
        _isAuthenticating = false;
      }
    }
  }
}

class _LockCurtain extends StatelessWidget {
  const _LockCurtain();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: Center(
        child: Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            color: theme.colorScheme.primaryContainer,
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.lock_outline_rounded,
            size: 38,
            color: theme.colorScheme.primary,
          ),
        ),
      ),
    );
  }
}

class _LockedScreen extends StatelessWidget {
  const _LockedScreen({
    required this.isAuthenticating,
    required this.authUnavailable,
    required this.onRetry,
  });

  final bool isAuthenticating;
  final bool authUnavailable;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Center(
                    child: Container(
                      width: 88,
                      height: 88,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primaryContainer,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.fingerprint,
                        size: 48,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    l10n.appLockTitle,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    authUnavailable
                        ? l10n.settingsBiometricUnavailable
                        : l10n.appLockBody,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: authUnavailable
                          ? theme.colorScheme.error
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 28),
                  FilledButton(
                    onPressed: isAuthenticating ? null : onRetry,
                    child: Text(l10n.appLockRetry),
                  ),
                  const SizedBox(height: 36),
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text(
                      '${l10n.appTitle} · ${AppConstants.developerName}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.3,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
