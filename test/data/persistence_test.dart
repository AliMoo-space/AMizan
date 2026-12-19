import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:amizan/data/database/app_database.dart';
import 'package:amizan/data/repositories/category_repository_impl.dart';
import 'package:amizan/data/repositories/period_repository_impl.dart';
import 'package:amizan/data/repositories/transaction_repository_impl.dart';
import 'package:amizan/domain/entities/category.dart';
import 'package:amizan/domain/entities/transaction.dart';

/// Phase 7 gap: nothing before this file proved that data survives an
/// app restart. A file-backed database is closed and reopened on the
/// same file, and every record — periods, transactions, the active
/// period and the computed balances — must come back intact.
void main() {
  test('data survives closing and reopening the database file', () async {
    final dir = await Directory.systemTemp.createTemp(
      'expense_tracker_persist',
    );
    addTearDown(() async {
      try {
        await dir.delete(recursive: true);
      } catch (_) {
        // Temp dir already gone; nothing to clean.
      }
    });
    final path = '${dir.path}/app.db';

    final db = AppDatabase.forTesting(NativeDatabase(File(path)));
    final periods = PeriodRepositoryImpl(db);
    final period = await periods.createFirstPeriod(
      name: 'P1',
      startDate: DateTime(2026, 1, 5),
      openingBalanceMinor: 100000,
    );
    final categories = CategoryRepositoryImpl(db);
    final food = await categories.addCategory(
      name: 'Food',
      type: CategoryType.expense,
      icon: 'restaurant',
      color: 0xFFEF6C00,
    );
    final foodId = food.id;
    final txs = TransactionRepositoryImpl(db);
    await txs.addTransaction(
      type: TransactionType.expense,
      amountMinor: 25000,
      categoryId: foodId,
      title: 'Lunch',
      date: DateTime(2026, 1, 10),
    );
    await db.close();

    // Simulate an app restart: a fresh connection on the same file.
    final reopened = AppDatabase.forTesting(NativeDatabase(File(path)));
    addTearDown(reopened.close);
    final periods2 = PeriodRepositoryImpl(reopened);

    final all = await periods2.getAllPeriods();
    expect(all.length, 1);
    expect(all.first.id, period.id);
    expect(all.first.isActive, isTrue);
    final active = await periods2.getActivePeriod();
    expect(active?.id, period.id);

    final summary = await periods2.getSummary(period.id);
    expect(summary.totalExpenseMinor, 25000);
    expect(summary.transactionCount, 1);
    // Opening 100,000 − expense 25,000 = 75,000.
    expect(await periods2.getAvailableBalanceMinor(), 75000);
    expect(await periods2.getAccumulatedSavingsMinor(), 0);
    expect(await periods2.getTotalFundsMinor(), 75000);

    final allTx = await TransactionRepositoryImpl(reopened)
        .getAllTransactions();
    expect(allTx.length, 1);
    expect(allTx.first.title, 'Lunch');
    expect(allTx.first.periodId, period.id);
  });
}
