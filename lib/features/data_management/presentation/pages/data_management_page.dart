import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_expense_tracker/l10n/app_localizations.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/app_dates.dart';
import '../../../common/widgets/app_about_card.dart';
import '../../../common/widgets/app_snack_bar.dart';
import '../../../periods/presentation/widgets/period_error_text.dart';
import '../cubit/data_management_cubit.dart';
import '../cubit/data_management_state.dart';

/// Data management: backup & restore, CSV export, About, Privacy.
///
/// Backup files are plain JSON with a schema version. Import is
/// two-step: the file is picked and validated first, and only after
/// the user confirms the warning dialog does anything get replaced.
/// A failed restore leaves the current data untouched.
class DataManagementPage extends StatelessWidget {
  const DataManagementPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<DataManagementCubit>();
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.dataManagementTitle)),
      body: BlocConsumer<DataManagementCubit, DataManagementState>(
        listenWhen: (DataManagementState previous,
                DataManagementState current) =>
            previous.message != current.message ||
            previous.error != current.error ||
            (previous.pendingImport == null && current.pendingImport != null),
        listener: (BuildContext context, DataManagementState state) {
          if (state.message != null) {
            final msg = _messageText(l10n, state.message!);
            if (state.message == 'dataManagementCleared' ||
                state.message == 'dataManagementBackupShared') {
              showInfoSnackBar(context, msg);
            } else {
              showSuccessSnackBar(context, msg);
            }
            cubit.clearMessage();
          } else if (state.error != null) {
            showErrorSnackBar(
              context,
              periodErrorMessage(l10n, state.error!),
            );
            cubit.clearMessage();
          } else if (state.pendingImport != null) {
            _showImportDialog(context, l10n);
          }
        },
        builder: (BuildContext context, DataManagementState state) {
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
            children: <Widget>[
              if (state.isBusy) const LinearProgressIndicator(),
              _SectionHeader(l10n.dataManagementBackupTitle),
              _GroupCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                      child: Text(
                        l10n.dataManagementBackupBody,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                    _ActionTile(
                      icon: Icons.backup_outlined,
                      title: l10n.dataManagementExportBackup,
                      onTap: state.isBusy ? null : cubit.exportBackup,
                    ),
                    const Divider(height: 1, indent: 64, endIndent: 16),
                    _ActionTile(
                      icon: Icons.share_outlined,
                      title: l10n.dataManagementShareBackup,
                      onTap: state.isBusy ? null : cubit.shareBackup,
                    ),
                    const Divider(height: 1, indent: 64, endIndent: 16),
                    _ActionTile(
                      icon: Icons.restore_outlined,
                      title: l10n.dataManagementImportBackup,
                      onTap: state.isBusy ? null : cubit.pickImportFile,
                    ),
                  ],
                ),
              ),
              _SectionHeader(l10n.dataManagementExportCsvTitle),
              _GroupCard(
                child: Column(
                  children: <Widget>[
                    _ActionTile(
                      icon: Icons.table_chart_outlined,
                      title: l10n.dataManagementExportTransactions,
                      onTap: state.isBusy ? null : cubit.exportTransactionsCsv,
                    ),
                    const Divider(height: 1, indent: 64, endIndent: 16),
                    _ActionTile(
                      icon: Icons.summarize_outlined,
                      title: l10n.dataManagementExportPeriods,
                      onTap: state.isBusy ? null : cubit.exportPeriodsCsv,
                    ),
                  ],
                ),
              ),
              _SectionHeader(l10n.dataManagementAboutTitle),
              const AppAboutCard(),
              _SectionHeader(l10n.dataManagementPrivacyTitle),
              _GroupCard(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    l10n.dataManagementPrivacyBody,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
              _SectionHeader(l10n.dataManagementDangerTitle),
              _GroupCard(
                borderColor: theme.colorScheme.error.withValues(alpha: 0.35),
                child: ListTile(
                  leading: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppTheme.expenseSoftOf(context),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.delete_forever_outlined,
                      size: 20,
                      color: theme.colorScheme.error,
                    ),
                  ),
                  title: Text(
                    l10n.dataManagementClearAllTitle,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: theme.colorScheme.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  trailing: Icon(
                    Icons.chevron_right,
                    color: theme.colorScheme.error,
                  ),
                  onTap: state.isBusy
                      ? null
                      : () => _showClearAllDialog(context, l10n),
                ),
              ),
              const SizedBox(height: 16),
            ],
          );
        },
      ),
    );
  }

  String _messageText(AppLocalizations l10n, String key) => switch (key) {
        'dataManagementBackupSaved' => l10n.dataManagementBackupSaved,
        'dataManagementBackupShared' => l10n.dataManagementBackupShared,
        'dataManagementExported' => l10n.dataManagementExported,
        'dataManagementImportDone' => l10n.dataManagementImportDone,
        'dataManagementCleared' => l10n.dataManagementCleared,
        _ => l10n.commonDone,
      };

  /// Two-step wipe confirmation: the tile tap opens this dialog,
  /// which spells out exactly what is deleted and what survives;
  /// only the danger button inside it wipes anything. After a
  /// successful wipe the page pops back to the shell, whose listener
  /// has already reloaded every cubit and switched to the home tab —
  /// so the app lands on the designed first-run welcome.
  Future<void> _showClearAllDialog(
    BuildContext context,
    AppLocalizations l10n,
  ) async {
    final cubit = context.read<DataManagementCubit>();
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: Text(l10n.dataManagementClearAllTitle),
        content: Text(l10n.dataManagementClearAllBody),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.dataManagementClearAllConfirm),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await cubit.clearAllData();
    if (context.mounted && cubit.state.error == null) {
      Navigator.of(context).popUntil((Route<dynamic> route) => route.isFirst);
    }
  }

  Future<void> _showImportDialog(
    BuildContext context,
    AppLocalizations l10n,
  ) async {
    final cubit = context.read<DataManagementCubit>();
    final document = cubit.state.pendingImport;
    if (document == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        final exportedAt = AppDates.format(
          DateFormat('yyyy-MM-dd HH:mm'),
          document.exportedAt,
        );
        return AlertDialog(
          title: Text(l10n.dataManagementImportTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(l10n.dataManagementImportBody),
              const SizedBox(height: 12),
              Text(
                l10n.dataManagementImportSummary(
                  exportedAt,
                  document.periods.length,
                  document.transactions.length,
                ),
              ),
            ],
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.commonCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.commonConfirm),
            ),
          ],
        );
      },
    );
    if (confirmed == true) {
      await cubit.confirmImport();
    } else {
      cubit.cancelImport();
    }
  }
}

class _GroupCard extends StatelessWidget {
  const _GroupCard({required this.child, this.borderColor});

  final Widget child;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppTheme.cardDecoration(
        context,
        radius: 18,
        borderColor: borderColor,
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(type: MaterialType.transparency, child: child),
    );
  }
}

class _BadgeIcon extends StatelessWidget {
  const _BadgeIcon({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, size: 20, color: theme.colorScheme.primary),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      leading: _BadgeIcon(icon: icon),
      title: Text(
        title,
        style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w500),
      ),
      trailing: Icon(
        Icons.chevron_right,
        color: theme.colorScheme.onSurfaceVariant,
      ),
      onTap: onTap,
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
      child: Text(
        title,
        style: theme.textTheme.titleSmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
