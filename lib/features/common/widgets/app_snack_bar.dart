import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';

/// Semantic visual variants for in-app floating notifications.
enum AppSnackBarType { success, error, warning, info }

OverlayEntry? _activeEntry;
VoidCallback? _activeImmediateRemove;

/// Immediately removes any currently visible floating notification.
void hideCurrentAppSnackBar() {
  _activeImmediateRemove?.call();
  _activeImmediateRemove = null;
  if (_activeEntry?.mounted ?? false) {
    _activeEntry?.remove();
  }
  _activeEntry = null;
}

/// Shows a redesigned top-floating notification toast above dialogs, bottom
/// sheets, navigation bars, and floating action buttons.
///
/// Replaces any currently visible toast immediately, supports swipe-up to
/// dismiss, adapts to light/dark Obsidian & Sapphire theme tokens and RTL/LTR
/// layouts, and supports an optional inline action button (such as Undo).
void showAppSnackBar(
  BuildContext context,
  String message, {
  AppSnackBarType type = AppSnackBarType.info,
  String? actionLabel,
  VoidCallback? onAction,
  Duration? duration,
}) {
  final overlay =
      Overlay.maybeOf(context, rootOverlay: true) ?? Overlay.maybeOf(context);
  if (overlay == null) return;

  hideCurrentAppSnackBar();

  if (type == AppSnackBarType.error) {
    HapticFeedback.lightImpact();
  }

  final theme = Theme.of(context);
  final textDirection = Directionality.of(context);
  final effectiveDuration =
      duration ??
      (actionLabel != null
          ? const Duration(seconds: 3)
          : const Duration(milliseconds: 2800));

  late final OverlayEntry entry;
  void removeNow() {
    if (entry.mounted) {
      entry.remove();
    }
    if (identical(_activeEntry, entry)) {
      _activeEntry = null;
      _activeImmediateRemove = null;
    }
  }

  entry = OverlayEntry(
    builder: (BuildContext overlayContext) => Theme(
      data: theme,
      child: Directionality(
        textDirection: textDirection,
        child: _TopToastOverlay(
          message: message,
          type: type,
          actionLabel: actionLabel,
          onAction: onAction,
          duration: effectiveDuration,
          onRemove: removeNow,
        ),
      ),
    ),
  );

  _activeEntry = entry;
  _activeImmediateRemove = removeNow;
  overlay.insert(entry);
}

/// Shows a success toast (Emerald token + check icon).
void showSuccessSnackBar(
  BuildContext context,
  String message, {
  String? actionLabel,
  VoidCallback? onAction,
  Duration? duration,
}) {
  showAppSnackBar(
    context,
    message,
    type: AppSnackBarType.success,
    actionLabel: actionLabel,
    onAction: onAction,
    duration: duration,
  );
}

/// Shows an error toast (Ruby-coral token + error icon).
void showErrorSnackBar(
  BuildContext context,
  String message, {
  Duration? duration,
}) {
  showAppSnackBar(
    context,
    message,
    type: AppSnackBarType.error,
    duration: duration ?? const Duration(milliseconds: 3400),
  );
}

/// Shows a warning toast (Warm amber token + warning icon).
void showWarningSnackBar(
  BuildContext context,
  String message, {
  Duration? duration,
}) {
  showAppSnackBar(
    context,
    message,
    type: AppSnackBarType.warning,
    duration: duration ?? const Duration(milliseconds: 3400),
  );
}

/// Shows an informational / neutral toast (Royal Sapphire token + info icon),
/// ideal for deletions with Undo or neutral confirmations.
void showInfoSnackBar(
  BuildContext context,
  String message, {
  String? actionLabel,
  VoidCallback? onAction,
  Duration? duration,
}) {
  showAppSnackBar(
    context,
    message,
    type: AppSnackBarType.info,
    actionLabel: actionLabel,
    onAction: onAction,
    duration: duration,
  );
}

class _TopToastOverlay extends StatefulWidget {
  const _TopToastOverlay({
    required this.message,
    required this.type,
    required this.duration,
    required this.onRemove,
    this.actionLabel,
    this.onAction,
  });

  final String message;
  final AppSnackBarType type;
  final Duration duration;
  final VoidCallback onRemove;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  State<_TopToastOverlay> createState() => _TopToastOverlayState();
}

class _TopToastOverlayState extends State<_TopToastOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;
  late final Animation<double> _scale;
  Timer? _dismissTimer;
  bool _isDismissing = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
      reverseDuration: const Duration(milliseconds: 180),
    );
    final enterCurve = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    _fade = Tween<double>(begin: 0.0, end: 1.0).animate(enterCurve);
    _slide = Tween<Offset>(
      begin: const Offset(0, -0.35),
      end: Offset.zero,
    ).animate(enterCurve);
    _scale = Tween<double>(begin: 0.96, end: 1.0).animate(enterCurve);

    _controller.forward();
    _dismissTimer = Timer(widget.duration, _dismissAnimated);
  }

  @override
  void dispose() {
    _dismissTimer?.cancel();
    _dismissTimer = null;
    _controller.dispose();
    super.dispose();
  }

  Future<void> _dismissAnimated() async {
    if (_isDismissing || !mounted) return;
    _isDismissing = true;
    _dismissTimer?.cancel();
    _dismissTimer = null;
    try {
      await _controller.reverse();
    } catch (_) {
      // Ignore if controller was already disposed during teardown.
    }
    widget.onRemove();
  }

  void _handleAction() {
    _dismissTimer?.cancel();
    _dismissTimer = null;
    final callback = widget.onAction;
    widget.onRemove();
    callback?.call();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final scheme = theme.colorScheme;

    final (Color accent, Color accentSoft, IconData icon) =
        switch (widget.type) {
          AppSnackBarType.success => (
            AppTheme.incomeOf(context),
            AppTheme.incomeSoftOf(context),
            Icons.check_circle_rounded,
          ),
          AppSnackBarType.error => (
            scheme.error,
            AppTheme.expenseSoftOf(context),
            Icons.error_outline_rounded,
          ),
          AppSnackBarType.warning => (
            scheme.secondary,
            AppTheme.warningSoftOf(context),
            Icons.warning_amber_rounded,
          ),
          AppSnackBarType.info => (
            scheme.primary,
            scheme.primaryContainer,
            Icons.info_outline_rounded,
          ),
        };

    final baseSurface = isDark ? AppTheme.surfaceHighDark : AppTheme.surface;
    final cardSurface = Color.alphaBlend(
      accent.withValues(alpha: isDark ? 0.12 : 0.05),
      baseSurface,
    );
    final borderColor = accent.withValues(alpha: isDark ? 0.40 : 0.28);

    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, kToolbarHeight + 4, 16, 0),
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: SlideTransition(
                position: _slide,
                child: FadeTransition(
                  opacity: _fade,
                  child: ScaleTransition(
                    scale: _scale,
                    child: Dismissible(
                      key: const ValueKey<String>('app_top_toast'),
                      direction: DismissDirection.up,
                      onDismissed: (_) {
                        _dismissTimer?.cancel();
                        widget.onRemove();
                      },
                      child: Material(
                        color: Colors.transparent,
                        child: Container(
                          decoration: BoxDecoration(
                            color: cardSurface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: borderColor, width: 1.2),
                            boxShadow: <BoxShadow>[
                              BoxShadow(
                                color: Colors.black.withValues(
                                  alpha: isDark ? 0.38 : 0.10,
                                ),
                                blurRadius: 20,
                                offset: const Offset(0, 8),
                              ),
                              if (!isDark)
                                BoxShadow(
                                  color: accent.withValues(alpha: 0.08),
                                  blurRadius: 12,
                                  offset: const Offset(0, 3),
                                ),
                            ],
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: widget.actionLabel == null
                                ? _dismissAnimated
                                : null,
                            child: Padding(
                              padding: const EdgeInsetsDirectional.fromSTEB(
                                12,
                                11,
                                12,
                                11,
                              ),
                              child: Row(
                                children: <Widget>[
                                  Container(
                                    width: 34,
                                    height: 34,
                                    decoration: BoxDecoration(
                                      color: accentSoft,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Icon(
                                      icon,
                                      size: 19,
                                      color: accent,
                                    ),
                                  ),
                                  const SizedBox(width: 11),
                                  Expanded(
                                    child: Text(
                                      widget.message,
                                      maxLines: 3,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(
                                            color: scheme.onSurface,
                                            fontWeight: FontWeight.w600,
                                            height: 1.35,
                                          ),
                                    ),
                                  ),
                                  if (widget.actionLabel != null &&
                                      widget.onAction != null) ...<Widget>[
                                    const SizedBox(width: 8),
                                    Material(
                                      color: accentSoft,
                                      borderRadius: BorderRadius.circular(10),
                                      clipBehavior: Clip.antiAlias,
                                      child: InkWell(
                                        onTap: _handleAction,
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 7,
                                          ),
                                          child: Text(
                                            widget.actionLabel!,
                                            style: theme.textTheme.labelMedium
                                                ?.copyWith(
                                                  color: accent,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
