import 'package:equatable/equatable.dart';

/// Kind of financial movement inside a [Project].
enum ProjectEntryType {
  /// Payment received from a client.
  income,

  /// Expense incurred for the project (hosting, tools, materials, etc.).
  expense,

  /// Payout transferred to a team member / partner.
  memberPayout,

  /// Transfer from the project's cash box to the user's active monthly period.
  transferToMonthly,

  /// Transfer from the project's cash box directly to accumulated savings.
  transferToSavings;

  String get storageValue => switch (this) {
    ProjectEntryType.income => 'income',
    ProjectEntryType.expense => 'expense',
    ProjectEntryType.memberPayout => 'member_payout',
    ProjectEntryType.transferToMonthly => 'transfer_to_monthly',
    ProjectEntryType.transferToSavings => 'transfer_to_savings',
  };

  static ProjectEntryType fromStorage(String value) => switch (value) {
    'income' => ProjectEntryType.income,
    'expense' => ProjectEntryType.expense,
    'member_payout' => ProjectEntryType.memberPayout,
    'transfer_to_monthly' => ProjectEntryType.transferToMonthly,
    'transfer_to_savings' => ProjectEntryType.transferToSavings,
    _ => ProjectEntryType.expense,
  };

  bool get isTransferOut =>
      this == ProjectEntryType.transferToMonthly ||
      this == ProjectEntryType.transferToSavings;
}

/// Destination when transferring funds out of a project into personal funds.
enum ProjectTransferDestination { monthlyPeriod, accumulatedSavings }

/// A single financial movement recorded inside a [Project].
class ProjectEntry extends Equatable {
  const ProjectEntry({
    required this.id,
    required this.projectId,
    required this.type,
    required this.amountMinor,
    required this.title,
    this.memberId,
    this.linkedTransactionId,
    required this.date,
    this.notes,
    required this.createdAt,
  });

  final int id;
  final int projectId;
  final ProjectEntryType type;
  final int amountMinor;
  final String title;
  final int? memberId;
  final int? linkedTransactionId;
  final DateTime date;
  final String? notes;
  final DateTime createdAt;

  @override
  List<Object?> get props => <Object?>[
    id,
    projectId,
    type,
    amountMinor,
    title,
    memberId,
    linkedTransactionId,
    date,
    notes,
    createdAt,
  ];
}
