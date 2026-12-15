import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:personal_expense_tracker/l10n/app_localizations.dart';
import '../../../common/widgets/app_snack_bar.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/app_dates.dart';
import '../../../../core/utils/digits.dart';
import '../../../../core/utils/money.dart';
import '../../../../domain/services/period_rules.dart';
import '../../../settings/presentation/cubit/settings_cubit.dart';
import '../../../statistics/presentation/cubit/statistics_cubit.dart';
import '../../../transactions/presentation/cubit/transactions_cubit.dart';
import '../cubit/periods_cubit.dart';
import '../cubit/periods_state.dart';
import '../widgets/period_error_text.dart';

/// Creates the very first financial period.
///
/// The user can start on any calendar date (not necessarily the 1st of a
/// month), customize the scheduled end date (defaulting to one monthly cycle),
/// and optionally set an opening balance (defaults to 0 for first-time users).
class StartFirstPeriodPage extends StatefulWidget {
  const StartFirstPeriodPage({super.key});

  @override
  State<StartFirstPeriodPage> createState() => _StartFirstPeriodPageState();
}

class _StartFirstPeriodPageState extends State<StartFirstPeriodPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  late final TextEditingController _openingBalanceController;
  final _notesController = TextEditingController();
  late DateTime _startDate;
  DateTime? _endDate;
  bool _endDateManuallyEdited = false;

  @override
  void initState() {
    super.initState();
    _startDate = AppDates.startOfDay(DateTime.now());
    _endDate = PeriodRules.defaultEndDateFor(_startDate);
    final defaultOpeningMinor =
        context.read<SettingsCubit>().state.defaultOpeningBalanceMinor;
    _openingBalanceController = TextEditingController(
      text: Money.formatEditable(defaultOpeningMinor),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _openingBalanceController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).languageCode;
    final dateFormat = DateFormat.yMMMd(locale);
    final currencyCode = context.watch<SettingsCubit>().state.currencyCode;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.startFirstPeriodTitle)),
      body: BlocListener<PeriodsCubit, PeriodsState>(
        listener: (BuildContext context, PeriodsState state) {
          if (state.errorCode != null) {
            showErrorSnackBar(
              context,
              periodErrorMessage(l10n, state.errorCode!),
            );
            context.read<PeriodsCubit>().clearError();
          }
        },
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            children: <Widget>[
              Text(l10n.startFirstPeriodBody),
              const SizedBox(height: 24),
              TextFormField(
                controller: _nameController,
                maxLength: 120,
                inputFormatters: const <TextInputFormatter>[
                  DigitNormalizingFormatter(),
                ],
                decoration: InputDecoration(labelText: l10n.periodName),
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 16),
              ListTile(
                tileColor: Theme.of(context).inputDecorationTheme.fillColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: Theme.of(context).colorScheme.outline,
                  ),
                ),
                title: Text(l10n.periodStartDate),
                subtitle: Text(AppDates.format(dateFormat, _startDate)),
                trailing: Icon(
                  Icons.calendar_today_outlined,
                  color: Theme.of(context).colorScheme.primary,
                ),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _startDate,
                    firstDate: DateTime(2000),
                    lastDate: DateTime(2100),
                  );
                  if (picked != null && mounted) {
                    final newStart = AppDates.startOfDay(picked);
                    setState(() {
                      _startDate = newStart;
                      if (!_endDateManuallyEdited ||
                          (_endDate != null && _endDate!.isBefore(newStart))) {
                        _endDate = PeriodRules.defaultEndDateFor(newStart);
                        _endDateManuallyEdited = false;
                      }
                    });
                  }
                },
              ),
              const SizedBox(height: 12),
              ListTile(
                tileColor: Theme.of(context).inputDecorationTheme.fillColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: Theme.of(context).colorScheme.outline,
                  ),
                ),
                title: Text(l10n.periodScheduledEndDate),
                subtitle: Text(
                  _endDate == null
                      ? l10n.periodOpenEnded
                      : AppDates.format(dateFormat, _endDate!),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    if (_endDate != null)
                      IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () => setState(() {
                          _endDate = null;
                          _endDateManuallyEdited = true;
                        }),
                      ),
                    Icon(
                      Icons.calendar_today_outlined,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ],
                ),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate:
                        _endDate ?? PeriodRules.defaultEndDateFor(_startDate),
                    firstDate: _startDate,
                    lastDate: DateTime(2100),
                  );
                  if (picked != null && mounted) {
                    setState(() {
                      _endDate = AppDates.startOfDay(picked);
                      _endDateManuallyEdited = true;
                    });
                  }
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _openingBalanceController,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  fontFeatures: AppTheme.tabularFigures,
                ),
                decoration: InputDecoration(
                  labelText: l10n.periodOpeningBalance,
                  suffixText: currencyCode,
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: const <TextInputFormatter>[
                  AmountInputFormatter(),
                ],
                validator: (String? value) {
                  final raw = (value ?? '').trim();
                  if (raw.isEmpty) return null;
                  final minor = Money.tryParseMajorToMinor(raw);
                  if (minor == null || minor < 0) {
                    return l10n.errorPeriodOpeningBalanceNegative;
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _notesController,
                inputFormatters: const <TextInputFormatter>[
                  DigitNormalizingFormatter(),
                ],
                decoration: InputDecoration(labelText: l10n.periodNotes),
                maxLines: 3,
              ),
              const SizedBox(height: 24),
              BlocBuilder<PeriodsCubit, PeriodsState>(
                builder: (BuildContext context, PeriodsState state) {
                  return FilledButton(
                    onPressed: state.isSaving
                        ? null
                        : () async {
                            if (!_formKey.currentState!.validate()) return;
                            final rawOpening =
                                _openingBalanceController.text.trim();
                            final openingMinor = rawOpening.isEmpty
                                ? 0
                                : Money.tryParseMajorToMinor(rawOpening)!;
                            final settingsCubit = context.read<SettingsCubit>();
                            final transactionsCubit =
                                context.read<TransactionsCubit>();
                            final statisticsCubit =
                                context.read<StatisticsCubit>();
                            final ok = await context
                                .read<PeriodsCubit>()
                                .startFirstPeriod(
                                  name: _nameController.text,
                                  startDate: _startDate,
                                  endDate: _endDate,
                                  openingBalanceMinor: openingMinor,
                                  notes: _notesController.text,
                                );
                            if (!ok) return;
                            await settingsCubit.setDefaultOpeningBalance(
                              openingMinor,
                            );
                            await transactionsCubit.load();
                            await statisticsCubit.load();
                            if (context.mounted) {
                              Navigator.of(context).pop();
                            }
                          },
                    child: state.isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(l10n.commonSave),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
