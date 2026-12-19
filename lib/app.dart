import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:amizan/l10n/app_localizations.dart';

import 'core/theme/app_theme.dart';
import 'features/settings/presentation/cubit/settings_cubit.dart';
import 'features/settings/presentation/cubit/settings_state.dart';
import 'features/settings/presentation/widgets/app_lock_gate.dart';
import 'features/shell/presentation/app_shell.dart';

/// Root widget. Rebuilds on settings changes so locale, theme and
/// direction (RTL/LTR) apply immediately.
class ExpenseTrackerApp extends StatelessWidget {
  const ExpenseTrackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SettingsCubit, SettingsState>(
      builder: (BuildContext context, SettingsState state) {
        return MaterialApp(
          onGenerateTitle: (BuildContext context) =>
              AppLocalizations.of(context)!.appTitle,
          debugShowCheckedModeBanner: false,
          locale: state.locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: <LocalizationsDelegate<dynamic>>[
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          localeResolutionCallback:
              (Locale? locale, Iterable<Locale> supported) {
            if (locale != null &&
                supported.any(
                  (Locale l) => l.languageCode == locale.languageCode,
                )) {
              return locale;
            }
            // Default to Arabic when the device locale is unsupported.
            return const Locale('ar');
          },
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: state.themeMode,
          builder: (BuildContext context, Widget? child) {
            return GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
              // Fix: Wrap root Navigator in AppLockGate so pushed routes and
              // dialogs are also covered when the app locks on resume.
              child: AppLockGate(child: child ?? const SizedBox.shrink()),
            );
          },
          home: const AppShell(),
        );
      },
    );
  }
}
