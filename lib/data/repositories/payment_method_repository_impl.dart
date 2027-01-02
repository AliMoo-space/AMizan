import 'package:drift/drift.dart';

import '../../core/errors/failures.dart';
import '../../domain/entities/payment_method.dart' as domain;
import '../../domain/repositories/payment_method_repository.dart';
import '../database/app_database.dart';
import '../database/tables.dart';

/// Drift implementation of [PaymentMethodRepository].
///
/// The app starts with no payment methods at all: the user creates
/// the methods they need (inline from the transaction form, or from
/// the Payment Methods screen). Methods are disabled rather than
/// deleted so old transactions keep their link.
class PaymentMethodRepositoryImpl implements PaymentMethodRepository {
  PaymentMethodRepositoryImpl(this._db);

  final AppDatabase _db;

  @override
  Future<List<domain.PaymentMethod>> getAllPaymentMethods() async {
    final rows = await (_db.select(_db.paymentMethods)
          ..orderBy([
            (PaymentMethods m) => OrderingTerm.desc(m.isActive),
            (PaymentMethods m) => OrderingTerm.asc(m.name),
          ]))
        .get();
    return rows.map(_toEntity).toList();
  }

  @override
  Future<List<domain.PaymentMethod>> getActivePaymentMethods() async {
    final rows = await (_db.select(_db.paymentMethods)
          ..where((m) => m.isActive.equals(true))
          ..orderBy([(PaymentMethods m) => OrderingTerm.asc(m.name)]))
        .get();
    return rows.map(_toEntity).toList();
  }

  @override
  Future<domain.PaymentMethod?> getPaymentMethodById(int id) async {
    final row = await (_db.select(_db.paymentMethods)
          ..where((m) => m.id.equals(id)))
        .getSingleOrNull();
    return row == null ? null : _toEntity(row);
  }

  @override
  Future<domain.PaymentMethod> addPaymentMethod({
    required String name,
    required domain.PaymentMethodType type,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw const ValidationFailure('payment_method_name_required');
    }
    if (await _existsWithName(trimmed)) {
      throw const ValidationFailure('payment_method_already_exists');
    }
    final id = await _db.into(_db.paymentMethods).insert(
      PaymentMethodsCompanion.insert(name: trimmed, type: type.name),
    );
    final created = await getPaymentMethodById(id);
    return created!;
  }

  @override
  Future<domain.PaymentMethod> updatePaymentMethod({
    required int id,
    required String name,
    required domain.PaymentMethodType type,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw const ValidationFailure('payment_method_name_required');
    }
    final existing = await getPaymentMethodById(id);
    if (existing == null) {
      throw const NotFoundFailure('payment_method_not_found');
    }
    if (await _existsWithName(trimmed, excludeId: id)) {
      throw const ValidationFailure('payment_method_already_exists');
    }
    await (_db.update(_db.paymentMethods)
          ..where((m) => m.id.equals(id)))
        .write(
          PaymentMethodsCompanion(
            name: Value<String>(trimmed),
            type: Value<String>(type.name),
          ),
        );
    final updated = await getPaymentMethodById(id);
    return updated!;
  }

  @override
  Future<void> setPaymentMethodActive(int id, bool isActive) async {
    final existing = await getPaymentMethodById(id);
    if (existing == null) {
      throw const NotFoundFailure('payment_method_not_found');
    }
    await (_db.update(_db.paymentMethods)
          ..where((m) => m.id.equals(id)))
        .write(PaymentMethodsCompanion(isActive: Value<bool>(isActive)));
  }

  @override
  Future<void> deletePaymentMethod(int id, {int? reassignToId}) async {
    await _db.transaction(() async {
      final existing = await getPaymentMethodById(id);
      if (existing == null) {
        throw const NotFoundFailure('payment_method_not_found');
      }
      if (reassignToId != null) {
        if (reassignToId == id) {
          throw const ValidationFailure('payment_method_same_replacement');
        }
        final target = await getPaymentMethodById(reassignToId);
        if (target == null) {
          throw const NotFoundFailure('payment_method_not_found');
        }
        await (_db.update(_db.transactions)
              ..where((t) => t.paymentMethodId.equals(id)))
            .write(
              TransactionsCompanion(
                paymentMethodId: Value<int?>(reassignToId),
              ),
            );
        await (_db.update(_db.recurringTransactions)
              ..where((r) => r.paymentMethodId.equals(id)))
            .write(
              RecurringTransactionsCompanion(
                paymentMethodId: Value<int?>(reassignToId),
              ),
            );
      }
      await (_db.delete(_db.paymentMethods)
            ..where((m) => m.id.equals(id)))
          .go();
    });
  }

  /// Case-insensitive duplicate check.
  Future<bool> _existsWithName(String name, {int? excludeId}) async {
    final rows = await _db.select(_db.paymentMethods).get();
    final wanted = name.toLowerCase();
    return rows.any(
      (row) =>
          row.name.toLowerCase() == wanted &&
          (excludeId == null || row.id != excludeId),
    );
  }

  domain.PaymentMethod _toEntity(PaymentMethod row) =>
      domain.PaymentMethod(
        id: row.id,
        name: row.name,
        type: switch (row.type) {
          'cash' => domain.PaymentMethodType.cash,
          'bank' => domain.PaymentMethodType.bank,
          'credit' => domain.PaymentMethodType.credit,
          'debit' => domain.PaymentMethodType.debit,
          'wallet' => domain.PaymentMethodType.wallet,
          _ => domain.PaymentMethodType.other,
        },
        isActive: row.isActive,
        createdAt: row.createdAt,
      );
}
