import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_expense_tracker/core/errors/failures.dart';
import 'package:personal_expense_tracker/data/database/app_database.dart';
import 'package:personal_expense_tracker/data/repositories/period_repository_impl.dart';
import 'package:personal_expense_tracker/data/repositories/transaction_repository_impl.dart';
import 'package:personal_expense_tracker/domain/usecases/periods/get_periods_overview.dart';
import 'package:personal_expense_tracker/features/projects/data/datasource/projects_local_datasource.dart';
import 'package:personal_expense_tracker/features/projects/data/repo/projects_repository_impl.dart';
import 'package:personal_expense_tracker/features/projects/domain/entities/project_entry.dart';

void main() {
  late AppDatabase db;
  late PeriodRepositoryImpl periods;
  late TransactionRepositoryImpl transactions;
  late ProjectsRepositoryImpl projects;
  late GetPeriodsOverview getPeriodsOverview;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    periods = PeriodRepositoryImpl(db);
    transactions = TransactionRepositoryImpl(db);
    projects = ProjectsRepositoryImpl(ProjectsLocalDataSource(db));
    getPeriodsOverview = GetPeriodsOverview(periods);
  });

  tearDown(() async {
    await db.close();
  });

  test('supports multiple concurrent active projects isolated from monthly balance', () async {
    await periods.createFirstPeriod(
      name: 'Dec',
      startDate: DateTime(2026, 12, 1),
      endDate: DateTime(2026, 12, 31),
      openingBalanceMinor: 1000000, // 10,000 EGP
    );

    final p1 = await projects.createProject(
      name: 'Mobile App',
      clientName: 'Client A',
      targetAmountMinor: 2500000, // 25,000
      startDate: DateTime(2026, 12, 5),
    );
    final p2 = await projects.createProject(
      name: 'Store Design',
      startDate: DateTime(2026, 12, 10),
    );

    await projects.addEntry(
      projectId: p1.id,
      type: ProjectEntryType.income,
      amountMinor: 1000000, // 10,000 deposit
      title: 'Deposit',
      date: DateTime(2026, 12, 6),
    );
    await projects.addEntry(
      projectId: p2.id,
      type: ProjectEntryType.income,
      amountMinor: 500000, // 5,000 deposit
      title: 'Upfront',
      date: DateTime(2026, 12, 11),
    );

    final overview = await projects.getProjectsOverview();
    expect(overview.activeProjects, hasLength(2));
    expect(overview.totalActiveAvailableMinor, 1500000);
    expect(overview.totalClientRemainingMinor, 1500000);

    // Home monthly balance and accumulated savings remain completely isolated!
    final periodOverview = await getPeriodsOverview();
    expect(periodOverview.availableBalanceMinor, 1000000);
    expect(periodOverview.accumulatedSavingsMinor, 0);
    expect(periodOverview.totalFundsMinor, 1000000);
  });

  test('tracks team members (Ahmed & Mohamed), agreed shares, payouts, and unpaid remaining', () async {
    final project = await projects.createProject(
      name: 'E-commerce',
      targetAmountMinor: 3000000,
      startDate: DateTime(2026, 12, 1),
    );

    final ahmed = await projects.addMember(
      projectId: project.id,
      name: 'Ahmed',
      role: 'Backend',
      agreedAmountMinor: 800000,
    );
    final mohamed = await projects.addMember(
      projectId: project.id,
      name: 'Mohamed',
      role: 'Designer',
      agreedAmountMinor: 600000,
    );

    await projects.addEntry(
      projectId: project.id,
      type: ProjectEntryType.income,
      amountMinor: 2000000,
      title: 'Milestone 1',
      date: DateTime(2026, 12, 5),
    );
    await projects.addEntry(
      projectId: project.id,
      type: ProjectEntryType.expense,
      amountMinor: 100000,
      title: 'Cloud Server',
      date: DateTime(2026, 12, 6),
    );
    await projects.addEntry(
      projectId: project.id,
      type: ProjectEntryType.memberPayout,
      amountMinor: 300000,
      title: 'First payout to Ahmed',
      memberId: ahmed.id,
      date: DateTime(2026, 12, 7),
    );
    await projects.addEntry(
      projectId: project.id,
      type: ProjectEntryType.memberPayout,
      amountMinor: 600000,
      title: 'Full share to Mohamed',
      memberId: mohamed.id,
      date: DateTime(2026, 12, 8),
    );

    final details = await projects.getProjectDetails(project.id);
    expect(details.summary.totalIncomeMinor, 2000000);
    expect(details.summary.totalExpenseMinor, 100000);
    expect(details.summary.totalMemberPayoutsMinor, 900000);
    expect(details.summary.netProfitMinor, 1000000);
    expect(details.summary.availableBalanceMinor, 1000000);
    expect(details.summary.remainingFromClientMinor, 1000000);

    final ahmedSummary = details.members.firstWhere(
      (m) => m.member.id == ahmed.id,
    );
    expect(ahmedSummary.paidMinor, 300000);
    expect(ahmedSummary.remainingMinor, 500000);
    expect(ahmedSummary.isFullyPaid, isFalse);

    final mohamedSummary = details.members.firstWhere(
      (m) => m.member.id == mohamed.id,
    );
    expect(mohamedSummary.paidMinor, 600000);
    expect(mohamedSummary.remainingMinor, 0);
    expect(mohamedSummary.isFullyPaid, isTrue);

    expect(details.unpaidMembers.map((m) => m.member.name), <String>['Ahmed']);
  });

  test('transfers to monthly cycle and accumulated savings update balances accurately and undo cleanly on entry delete', () async {
    final period = await periods.createFirstPeriod(
      name: 'Dec',
      startDate: DateTime(2026, 12, 1),
      endDate: DateTime(2026, 12, 31),
      openingBalanceMinor: 500000,
    );
    final project = await projects.createProject(
      name: 'Website',
      startDate: DateTime(2026, 12, 1),
    );
    await projects.addEntry(
      projectId: project.id,
      type: ProjectEntryType.income,
      amountMinor: 1000000,
      title: 'Deposit',
      date: DateTime(2026, 12, 5),
    );

    // 1. Transfer 4,000 to monthly cycle -> becomes income in active period.
    final monthlyTransfer = await projects.transferFunds(
      projectId: project.id,
      destination: ProjectTransferDestination.monthlyPeriod,
      amountMinor: 400000,
      title: 'Transfer from Website',
      categoryName: 'Projects',
      date: DateTime(2026, 12, 10),
    );
    expect(monthlyTransfer.linkedTransactionId, isNotNull);

    // 2. Transfer 3,000 directly to accumulated savings -> increases savings
    //    without changing monthly available balance!
    await projects.transferFunds(
      projectId: project.id,
      destination: ProjectTransferDestination.accumulatedSavings,
      amountMinor: 300000,
      title: 'Save from Website',
      categoryName: 'Projects',
      date: DateTime(2026, 12, 11),
    );

    final details = await projects.getProjectDetails(project.id);
    // Net profit remains 10,000; remaining cash in box = 10,000 - 4,000 - 3,000 = 3,000.
    expect(details.summary.netProfitMinor, 1000000);
    expect(details.summary.totalTransferredMinor, 700000);
    expect(details.summary.availableBalanceMinor, 300000);

    final periodOverview = await getPeriodsOverview();
    expect(periodOverview.availableBalanceMinor, 900000); // 5k + 4k
    expect(periodOverview.accumulatedSavingsMinor, 300000); // +3k direct savings
    expect(periodOverview.totalFundsMinor, 1200000); // 9k + 3k

    final periodTxs = await transactions.getTransactionsForPeriod(period.id);
    expect(periodTxs, hasLength(1));
    expect(periodTxs.first.amountMinor, 400000);

    // Over-transferring beyond remaining 3,000 fails cleanly.
    await expectLater(
      () => projects.transferFunds(
        projectId: project.id,
        destination: ProjectTransferDestination.accumulatedSavings,
        amountMinor: 400000,
        title: 'Too much',
        categoryName: 'Projects',
        date: DateTime(2026, 12, 12),
      ),
      throwsA(
        isA<ValidationFailure>().having(
          (f) => f.message,
          'message',
          'project_insufficient_balance',
        ),
      ),
    );

    // Deleting the monthly transfer entry also deletes the linked income tx.
    await projects.deleteEntry(monthlyTransfer.id);
    final afterDeleteOverview = await getPeriodsOverview();
    expect(afterDeleteOverview.availableBalanceMinor, 500000);
    expect(await transactions.getTransactionsForPeriod(period.id), isEmpty);
  });

  test('closing a project supports split settlement and makes the project read-only', () async {
    await periods.createFirstPeriod(
      name: 'Dec',
      startDate: DateTime(2026, 12, 1),
      endDate: DateTime(2026, 12, 31),
      openingBalanceMinor: 200000,
    );
    final project = await projects.createProject(
      name: 'Branding',
      startDate: DateTime(2026, 12, 1),
    );
    await projects.addEntry(
      projectId: project.id,
      type: ProjectEntryType.income,
      amountMinor: 1000000,
      title: 'Full payment',
      date: DateTime(2026, 12, 10),
    );

    final closed = await projects.closeProject(
      projectId: project.id,
      endDate: DateTime(2026, 12, 20),
      transferToMonthlyMinor: 600000,
      transferToSavingsMinor: 400000,
      transferTitle: 'Close Branding',
      categoryName: 'Projects',
    );
    expect(closed.isActive, isFalse);
    expect(closed.endDate, DateTime(2026, 12, 20));

    final details = await projects.getProjectDetails(project.id);
    expect(details.summary.availableBalanceMinor, 0);
    expect(details.summary.netProfitMinor, 1000000);

    final periodOverview = await getPeriodsOverview();
    expect(periodOverview.availableBalanceMinor, 800000); // 2k + 6k
    expect(periodOverview.accumulatedSavingsMinor, 400000);
    expect(periodOverview.totalFundsMinor, 1200000);

    // Closed project rejects further modifications.
    await expectLater(
      () => projects.addEntry(
        projectId: project.id,
        type: ProjectEntryType.expense,
        amountMinor: 10000,
        title: 'Late expense',
        date: DateTime(2026, 12, 21),
      ),
      throwsA(
        isA<ValidationFailure>().having(
          (f) => f.message,
          'message',
          'project_closed_immutable',
        ),
      ),
    );
  });
}
