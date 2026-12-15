import 'package:equatable/equatable.dart';

/// Lifecycle status of an open project cycle.
/// Multiple projects may be [ProjectStatus.active] simultaneously.
enum ProjectStatus { active, closed }

/// An open-ended project cycle (e.g. freelance project, contract, event,
/// side business) with isolated cashflow that can optionally transfer
/// funds to the user's monthly period or accumulated savings.
class Project extends Equatable {
  const Project({
    required this.id,
    required this.name,
    this.clientName,
    this.targetAmountMinor,
    required this.startDate,
    this.endDate,
    required this.status,
    this.notes,
    required this.createdAt,
    this.closedAt,
  });

  final int id;
  final String name;
  final String? clientName;

  /// Optional agreed total project value in minor units (used to track
  /// collected progress and remaining balance owed by the client).
  final int? targetAmountMinor;

  /// Calendar start date (start of day).
  final DateTime startDate;

  /// Closing date when [status] is [ProjectStatus.closed], null while active.
  final DateTime? endDate;
  final ProjectStatus status;
  final String? notes;
  final DateTime createdAt;
  final DateTime? closedAt;

  bool get isActive => status == ProjectStatus.active;

  Project copyWith({
    int? id,
    String? name,
    String? clientName,
    bool clearClientName = false,
    int? targetAmountMinor,
    bool clearTargetAmount = false,
    DateTime? startDate,
    DateTime? endDate,
    bool clearEndDate = false,
    ProjectStatus? status,
    String? notes,
    bool clearNotes = false,
    DateTime? createdAt,
    DateTime? closedAt,
    bool clearClosedAt = false,
  }) => Project(
    id: id ?? this.id,
    name: name ?? this.name,
    clientName: clearClientName ? null : (clientName ?? this.clientName),
    targetAmountMinor: clearTargetAmount
        ? null
        : (targetAmountMinor ?? this.targetAmountMinor),
    startDate: startDate ?? this.startDate,
    endDate: clearEndDate ? null : (endDate ?? this.endDate),
    status: status ?? this.status,
    notes: clearNotes ? null : (notes ?? this.notes),
    createdAt: createdAt ?? this.createdAt,
    closedAt: clearClosedAt ? null : (closedAt ?? this.closedAt),
  );

  @override
  List<Object?> get props => <Object?>[
    id,
    name,
    clientName,
    targetAmountMinor,
    startDate,
    endDate,
    status,
    notes,
    createdAt,
    closedAt,
  ];
}
