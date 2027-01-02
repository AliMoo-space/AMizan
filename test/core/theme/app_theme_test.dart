import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:amizan/core/theme/app_theme.dart';
import 'package:amizan/core/utils/category_icons.dart';

double _contrastRatio(Color a, Color b) {
  final l1 = a.computeLuminance();
  final l2 = b.computeLuminance();
  final lighter = l1 > l2 ? l1 : l2;
  final darker = l1 > l2 ? l2 : l1;
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  group('AppTheme color contrast & completeness', () {
    test('light theme semantic and container pairs meet WCAG AA', () {
      final scheme = AppTheme.light.colorScheme;

      expect(_contrastRatio(scheme.onPrimary, scheme.primary),
          greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(scheme.onPrimaryContainer, scheme.primaryContainer),
          greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(scheme.primary, scheme.primaryContainer),
          greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(scheme.onSecondary, scheme.secondary),
          greaterThanOrEqualTo(4.5));
      expect(
          _contrastRatio(
              scheme.onSecondaryContainer, scheme.secondaryContainer),
          greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(scheme.onError, scheme.error),
          greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(scheme.error, AppTheme.expenseSoft),
          greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(AppTheme.income, scheme.surface),
          greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(AppTheme.income, AppTheme.incomeSoft),
          greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(scheme.secondary, scheme.surface),
          greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(scheme.secondary, AppTheme.warningSoft),
          greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(scheme.onSurface, scheme.surface),
          greaterThanOrEqualTo(7.0));
      expect(_contrastRatio(scheme.onSurfaceVariant, scheme.surface),
          greaterThanOrEqualTo(4.5));
      // Ensure no Material 3 default purple secondaryContainer leaked.
      expect(scheme.secondaryContainer, AppTheme.primarySoft);
    });

    test('dark theme semantic and container pairs meet WCAG AA', () {
      final scheme = AppTheme.dark.colorScheme;

      expect(_contrastRatio(scheme.onPrimary, scheme.primary),
          greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(scheme.onPrimaryContainer, scheme.primaryContainer),
          greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(scheme.primary, scheme.primaryContainer),
          greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(scheme.onSecondary, scheme.secondary),
          greaterThanOrEqualTo(4.5));
      expect(
          _contrastRatio(
              scheme.onSecondaryContainer, scheme.secondaryContainer),
          greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(scheme.onError, scheme.error),
          greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(scheme.error, AppTheme.expenseSoftDark),
          greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(AppTheme.incomeDark, scheme.surface),
          greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(AppTheme.incomeDark, AppTheme.incomeSoftDark),
          greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(scheme.secondary, scheme.surface),
          greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(scheme.secondary, AppTheme.warningSoftDark),
          greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(scheme.onSurface, scheme.surface),
          greaterThanOrEqualTo(7.0));
      expect(_contrastRatio(scheme.onSurfaceVariant, scheme.surface),
          greaterThanOrEqualTo(4.5));
      // Ensure no Material 3 default purple secondaryContainer leaked.
      expect(scheme.secondaryContainer, AppTheme.primarySoftDark);
    });

    test(
        'light and dark borders remain clearly distinguishable on surfaces and inputs',
        () {
      final light = AppTheme.light;
      final lightScheme = light.colorScheme;
      expect(lightScheme.outline, isNot(equals(lightScheme.outlineVariant)));
      expect(
        _contrastRatio(
            lightScheme.outlineVariant, light.scaffoldBackgroundColor),
        greaterThanOrEqualTo(1.45),
      );
      expect(
        _contrastRatio(lightScheme.outlineVariant, lightScheme.surface),
        greaterThanOrEqualTo(1.55),
      );
      expect(
        _contrastRatio(lightScheme.outline, lightScheme.surface),
        greaterThanOrEqualTo(2.7),
      );
      expect(
        _contrastRatio(
          lightScheme.outline,
          light.inputDecorationTheme.fillColor!,
        ),
        greaterThanOrEqualTo(2.7),
      );

      final dark = AppTheme.dark;
      final darkScheme = dark.colorScheme;
      expect(darkScheme.outline, isNot(equals(darkScheme.outlineVariant)));
      expect(
        _contrastRatio(darkScheme.outlineVariant, dark.scaffoldBackgroundColor),
        greaterThanOrEqualTo(2.0),
      );
      expect(
        _contrastRatio(darkScheme.outlineVariant, darkScheme.surface),
        greaterThanOrEqualTo(1.9),
      );
      expect(
        _contrastRatio(darkScheme.outline, darkScheme.surface),
        greaterThanOrEqualTo(3.0),
      );
      expect(
        _contrastRatio(
          darkScheme.outline,
          dark.inputDecorationTheme.fillColor!,
        ),
        greaterThanOrEqualTo(2.7),
      );
    });

    testWidgets(
        'all category picker colors stay legible in light and dark mode', (
      WidgetTester tester,
    ) async {
      for (final theme in <ThemeData>[AppTheme.light, AppTheme.dark]) {
        late BuildContext capturedContext;
        await tester.pumpWidget(
          MaterialApp(
            key: ValueKey<Brightness>(theme.brightness),
            theme: theme,
            home: Builder(
              builder: (BuildContext context) {
                capturedContext = context;
                return const SizedBox.shrink();
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        final surface = theme.colorScheme.surface;
        for (final colorValue in <int>{
          ...CategoryIcons.pickerColors,
          ...CategoryIcons.incomePickerColors,
        }) {
          final adapted = AppTheme.categoryColorOf(capturedContext, colorValue);
          final ratio = _contrastRatio(adapted, surface);
          expect(
            ratio,
            greaterThanOrEqualTo(3.8),
            reason:
                'Color 0x${colorValue.toRadixString(16)} adapted to $adapted '
                'had low contrast ($ratio) on $surface (${theme.brightness})',
          );
        }
      }
    });

    test('all income and expense picker icons map to explicit icons', () {
      for (final iconName in <String>[
        ...CategoryIcons.incomePickerIcons,
        ...CategoryIcons.expensePickerIcons,
      ]) {
        expect(
          CategoryIcons.fromName(iconName),
          isNot(equals(Icons.circle_outlined)),
          reason: 'Picker icon "$iconName" fell back to default circle icon',
        );
        expect(
          CategoryIcons.pickerColors,
          contains(CategoryIcons.suggestedColorFor(iconName)),
          reason:
              'Suggested color for "$iconName" is not in CategoryIcons.pickerColors',
        );
      }
    });
  });
}
