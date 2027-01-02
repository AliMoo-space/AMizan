import '../../entities/payment_method.dart';
import '../../repositories/payment_method_repository.dart';
import '../../repositories/settings_repository.dart';

/// Ensures a default Cash payment method ("نقدي" / "Cash") exists on initial
/// setup so new transactions default to Cash out-of-the-box.
///
/// Controlled by a one-time settings flag (`defaultCashSeeded`) so that if
/// the user explicitly deletes Cash later, it is never silently re-created.
class EnsureDefaultPaymentMethod {
  const EnsureDefaultPaymentMethod(this._paymentMethods, this._settings);

  final PaymentMethodRepository _paymentMethods;
  final SettingsRepository _settings;

  Future<PaymentMethod?> call() async {
    final settings = await _settings.load();
    if (settings.defaultCashSeeded) return null;

    final existing = await _paymentMethods.getAllPaymentMethods();
    final existingCash = existing
        .where((PaymentMethod m) => m.type == PaymentMethodType.cash)
        .firstOrNull;
    if (existingCash != null) {
      await _settings.save(settings.copyWith(defaultCashSeeded: true));
      return null;
    }

    final defaultName =
        settings.locale.languageCode == 'en' ? 'Cash' : 'نقدي';
    final created = await _paymentMethods.addPaymentMethod(
      name: defaultName,
      type: PaymentMethodType.cash,
    );
    await _settings.save(settings.copyWith(defaultCashSeeded: true));
    return created;
  }
}
