import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:amizan/core/errors/failures.dart';
import 'package:amizan/data/database/app_database.dart';
import 'package:amizan/data/repositories/savings_repository_impl.dart';
import 'package:amizan/domain/entities/savings_goal.dart';
import 'package:amizan/domain/repositories/savings_repository.dart';

void main() {
  late AppDatabase db;
  late SavingsRepository goals;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    goals = SavingsRepositoryImpl(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('createGoal stores the goal with zero saved', () async {
    final goal = await goals.createGoal(
      name: 'New laptop',
      targetMinor: 5000000,
      targetDate: DateTime(2026, 12, 31),
      icon: 'laptop',
    );
    expect(goal.id, greaterThan(0));
    expect(goal.savedMinor, 0);
    expect(goal.progressRatio, 0);
    expect(goal.remainingMinor, 5000000);
    expect(goal.isCompleted, isFalse);
    expect(await goals.getTotalSavedMinor(), 0);
  });

  test('createGoal rejects an empty name or a non-positive target', () async {
    await expectLater(
      () => goals.createGoal(name: '  ', targetMinor: 1000),
      throwsA(isA<ValidationFailure>()),
    );
    await expectLater(
      () => goals.createGoal(name: 'Goal', targetMinor: 0),
      throwsA(isA<ValidationFailure>()),
    );
  });

  test('deposit records a movement and increases the saved amount', () async {
    final goal = await goals.createGoal(name: 'Trip', targetMinor: 200000);
    final updated = await goals.deposit(
      goalId: goal.id,
      amountMinor: 50000,
      note: 'January salary',
    );
    expect(updated.savedMinor, 50000);
    expect(updated.progressRatio, 0.25);
    expect(updated.remainingMinor, 150000);

    final movements = await goals.getMovements(goal.id);
    expect(movements, hasLength(1));
    expect(movements.first.type, GoalMovementType.deposit);
    expect(movements.first.amountMinor, 50000);
    expect(movements.first.note, 'January salary');
    expect(await goals.getTotalSavedMinor(), 50000);
  });

  test('withdraw decreases the saved amount and is documented', () async {
    final goal = await goals.createGoal(name: 'Trip', targetMinor: 200000);
    await goals.deposit(goalId: goal.id, amountMinor: 80000);
    final updated = await goals.withdraw(
      goalId: goal.id,
      amountMinor: 30000,
    );
    expect(updated.savedMinor, 50000);
    final movements = await goals.getMovements(goal.id);
    expect(movements, hasLength(2));
    expect(movements.first.type, GoalMovementType.withdraw);
  });

  test('withdraw more than the saved balance fails and changes nothing',
      () async {
    final goal = await goals.createGoal(name: 'Trip', targetMinor: 200000);
    await goals.deposit(goalId: goal.id, amountMinor: 10000);
    await expectLater(
      () => goals.withdraw(goalId: goal.id, amountMinor: 10001),
      throwsA(isA<ValidationFailure>()),
    );
    final unchanged = await goals.getGoalById(goal.id);
    expect(unchanged!.savedMinor, 10000);
    expect(await goals.getMovements(goal.id), hasLength(1));
  });

  test('deposit to a missing goal fails', () async {
    await expectLater(
      () => goals.deposit(goalId: 999, amountMinor: 1000),
      throwsA(isA<NotFoundFailure>()),
    );
  });

  test('updateGoal changes name and target but never the saved amount',
      () async {
    final goal = await goals.createGoal(name: 'Trip', targetMinor: 200000);
    await goals.deposit(goalId: goal.id, amountMinor: 50000);
    final updated = await goals.updateGoal(
      id: goal.id,
      name: 'Big trip',
      targetMinor: 300000,
      targetDate: DateTime(2027, 6, 1),
      icon: 'flight',
    );
    expect(updated.name, 'Big trip');
    expect(updated.targetMinor, 300000);
    expect(updated.savedMinor, 50000);
    expect(updated.icon, 'flight');
  });

  test('deleteGoal removes the goal and its movements', () async {
    final goal = await goals.createGoal(name: 'Trip', targetMinor: 200000);
    await goals.deposit(goalId: goal.id, amountMinor: 50000);
    await goals.deleteGoal(goal.id);
    expect(await goals.getAllGoals(), isEmpty);
    expect(await goals.getTotalSavedMinor(), 0);
    await expectLater(
      () => goals.deleteGoal(goal.id),
      throwsA(isA<NotFoundFailure>()),
    );
  });

  test('total saved sums all goals', () async {
    final a = await goals.createGoal(name: 'A', targetMinor: 100000);
    final b = await goals.createGoal(name: 'B', targetMinor: 100000);
    await goals.deposit(goalId: a.id, amountMinor: 30000);
    await goals.deposit(goalId: b.id, amountMinor: 20000);
    await goals.withdraw(goalId: b.id, amountMinor: 5000);
    expect(await goals.getTotalSavedMinor(), 45000);
  });
}
