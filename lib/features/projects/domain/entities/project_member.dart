import 'package:equatable/equatable.dart';

/// A collaborator or partner working on a [Project] who can receive payouts.
class ProjectMember extends Equatable {
  const ProjectMember({
    required this.id,
    required this.projectId,
    required this.name,
    this.role,
    this.agreedAmountMinor,
    required this.createdAt,
  });

  final int id;
  final int projectId;
  final String name;
  final String? role;

  /// Optional agreed fixed payout in minor units.
  final int? agreedAmountMinor;
  final DateTime createdAt;

  ProjectMember copyWith({
    int? id,
    int? projectId,
    String? name,
    String? role,
    bool clearRole = false,
    int? agreedAmountMinor,
    bool clearAgreedAmount = false,
    DateTime? createdAt,
  }) => ProjectMember(
    id: id ?? this.id,
    projectId: projectId ?? this.projectId,
    name: name ?? this.name,
    role: clearRole ? null : (role ?? this.role),
    agreedAmountMinor: clearAgreedAmount
        ? null
        : (agreedAmountMinor ?? this.agreedAmountMinor),
    createdAt: createdAt ?? this.createdAt,
  );

  @override
  List<Object?> get props => <Object?>[
    id,
    projectId,
    name,
    role,
    agreedAmountMinor,
    createdAt,
  ];
}

/// A project member together with their payout totals.
class ProjectMemberSummary extends Equatable {
  const ProjectMemberSummary({
    required this.member,
    required this.paidMinor,
    required this.payoutCount,
  });

  final ProjectMember member;
  final int paidMinor;
  final int payoutCount;

  /// Remaining amount owed to this member when an agreed amount is set.
  /// Can be negative if more than the agreed amount was paid.
  int? get remainingMinor => member.agreedAmountMinor == null
      ? null
      : member.agreedAmountMinor! - paidMinor;

  /// Positive unpaid obligation (0 if fully paid or no agreed amount).
  int get unpaidRemainingMinor {
    final remaining = remainingMinor;
    if (remaining == null || remaining <= 0) return 0;
    return remaining;
  }

  bool get isFullyPaid =>
      member.agreedAmountMinor != null && paidMinor >= member.agreedAmountMinor!;

  double? get progressRatio {
    final agreed = member.agreedAmountMinor;
    if (agreed == null || agreed <= 0) return null;
    return paidMinor / agreed;
  }

  @override
  List<Object?> get props => <Object?>[member, paidMinor, payoutCount];
}
