import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:amizan/l10n/app_localizations.dart';

import '../../../../core/utils/app_dates.dart';

/// Warning dialog displayed when the user attempts to close an active
/// financial period strictly before its scheduled [scheduledEndDate].
///
/// Returns `true` when the user explicitly confirms continuing with early
/// closing, or `false`/null when cancelled (leaving all data untouched).
Future<bool?> showEarlyCloseWarningDialog(
  BuildContext context, {
  required DateTime scheduledEndDate,
}) {
  final l10n = AppLocalizations.of(context)!;
  final locale = Localizations.localeOf(context).languageCode;
  final formattedDate = AppDates.format(
    DateFormat.yMMMd(locale),
    scheduledEndDate,
  );
  return showDialog<bool>(
    context: context,
    builder: (BuildContext dialogContext) => AlertDialog(
      title: Text(l10n.earlyCloseWarningTitle),
      content: Text(l10n.earlyCloseWarningBody(formattedDate)),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(l10n.earlyCloseContinue),
        ),
      ],
    ),
  );
}
