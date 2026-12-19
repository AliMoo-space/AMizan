import 'package:amizan/l10n/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/di/injection.dart';
import '../../../core/services/external_link_service.dart';
import '../../../core/theme/app_theme.dart';
import 'app_snack_bar.dart';

/// Opens a clean bottom sheet presenting AMizan info, Ali Mohamed's
/// developer profile, interactive Portfolio/LinkedIn/GitHub links, and
/// a one-tap Share App action.
Future<void> showAppAboutSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (BuildContext sheetContext) {
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        child: const AppAboutCard(showDescription: true),
      );
    },
  );
}

/// Shared About & Developer Attribution card used in Settings, Data
/// Management, and the About bottom sheet. Follows the Obsidian & Sapphire
/// theme tokens and adapts to light/dark modes and Arabic/English layouts.
///
/// The developer's name is intentionally kept in English (`Ali Mohamed`)
/// across all locales.
class AppAboutCard extends StatelessWidget {
  const AppAboutCard({super.key, this.showDescription = true});

  final bool showDescription;

  Future<void> _openOrCopyLink(
    BuildContext context, {
    required String label,
    required String url,
  }) async {
    final l10n = AppLocalizations.of(context)!;
    final linkService = getIt.isRegistered<ExternalLinkService>()
        ? getIt<ExternalLinkService>()
        : PlatformExternalLinkService();
    final opened = await linkService.openUrl(url);
    if (!opened && context.mounted) {
      await Clipboard.setData(ClipboardData(text: url));
      if (context.mounted) {
        showInfoSnackBar(context, l10n.aboutLinkCopied(label));
      }
    }
  }

  Future<void> _copyLink(
    BuildContext context, {
    required String label,
    required String url,
  }) async {
    final l10n = AppLocalizations.of(context)!;
    HapticFeedback.selectionClick();
    await Clipboard.setData(ClipboardData(text: url));
    if (context.mounted) {
      showSuccessSnackBar(context, l10n.aboutLinkCopied(label));
    }
  }

  Future<void> _shareApp(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    try {
      await SharePlus.instance.share(
        ShareParams(
          text: l10n.aboutShareMessage,
          subject: l10n.appTitle,
        ),
      );
    } on Exception {
      await Clipboard.setData(ClipboardData(text: l10n.aboutShareMessage));
      if (context.mounted) {
        showInfoSnackBar(context, l10n.aboutLinkCopied(l10n.appTitle));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return Container(
      decoration: AppTheme.cardDecoration(context, radius: 18),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            // App identity header
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: theme.colorScheme.outlineVariant,
                        width: 1,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Image.asset(
                      'assets/icons/app_icon.png',
                      fit: BoxFit.cover,
                      errorBuilder: (
                        BuildContext context,
                        Object error,
                        StackTrace? stackTrace,
                      ) =>
                          ColoredBox(
                        color: theme.colorScheme.primaryContainer,
                        child: Icon(
                          Icons.account_balance_wallet_rounded,
                          size: 22,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          l10n.appTitle,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.dataManagementVersion(AppConstants.appVersion),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (showDescription)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                child: Text(
                  l10n.dataManagementAboutBody,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    height: 1.45,
                  ),
                ),
              ),
            const Divider(height: 1, indent: 16, endIndent: 16),

            // Developer spotlight
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      gradient: AppTheme.heroGradientOf(context),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: const Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(
                        'AM',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          l10n.aboutDeveloperCredit,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.aboutDeveloperRole,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Interactive developer links
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
              child: Text(
                l10n.aboutDeveloperConnectTitle,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Column(
                children: <Widget>[
                  _DeveloperLinkRow(
                    icon: Icons.language_rounded,
                    label: l10n.aboutLinkPortfolio,
                    displayUrl: AppConstants.developerPortfolioDisplay,
                    onTap: () => _openOrCopyLink(
                      context,
                      label: l10n.aboutLinkPortfolio,
                      url: AppConstants.developerPortfolioUrl,
                    ),
                    onLongPress: () => _copyLink(
                      context,
                      label: l10n.aboutLinkPortfolio,
                      url: AppConstants.developerPortfolioUrl,
                    ),
                  ),
                  const SizedBox(height: 6),
                  _DeveloperLinkRow(
                    icon: Icons.work_outline_rounded,
                    label: l10n.aboutLinkLinkedIn,
                    displayUrl: AppConstants.developerLinkedInDisplay,
                    onTap: () => _openOrCopyLink(
                      context,
                      label: l10n.aboutLinkLinkedIn,
                      url: AppConstants.developerLinkedInUrl,
                    ),
                    onLongPress: () => _copyLink(
                      context,
                      label: l10n.aboutLinkLinkedIn,
                      url: AppConstants.developerLinkedInUrl,
                    ),
                  ),
                  const SizedBox(height: 6),
                  _DeveloperLinkRow(
                    icon: Icons.code_rounded,
                    label: l10n.aboutLinkGitHub,
                    displayUrl: AppConstants.developerGitHubDisplay,
                    onTap: () => _openOrCopyLink(
                      context,
                      label: l10n.aboutLinkGitHub,
                      url: AppConstants.developerGitHubUrl,
                    ),
                    onLongPress: () => _copyLink(
                      context,
                      label: l10n.aboutLinkGitHub,
                      url: AppConstants.developerGitHubUrl,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Text(
                l10n.aboutLinkHint,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            const Divider(height: 1, indent: 16, endIndent: 16),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => _shareApp(context),
                  icon: const Icon(Icons.share_rounded, size: 18),
                  label: Text(l10n.aboutShareApp),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DeveloperLinkRow extends StatelessWidget {
  const _DeveloperLinkRow({
    required this.icon,
    required this.label,
    required this.displayUrl,
    required this.onTap,
    required this.onLongPress,
  });

  final IconData icon;
  final String label;
  final String displayUrl;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: theme.colorScheme.outlineVariant.withValues(alpha: 0.7),
              width: 1,
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: <Widget>[
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(
                  icon,
                  size: 18,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(
                        displayUrl,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontSize: 11.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.open_in_new_rounded,
                size: 16,
                color: theme.colorScheme.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
