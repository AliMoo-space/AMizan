import 'package:equatable/equatable.dart';

import '../../../../domain/entities/category.dart';

/// State of the categories feature.
class CategoriesState extends Equatable {
  const CategoriesState({
    required this.categories,
    this.hiddenPresetKeys = const <String>{},
    this.isLoading = false,
    this.isSaving = false,
    this.errorCode,
  });

  factory CategoriesState.initial() => const CategoriesState(
    categories: <Category>[],
    isLoading: true,
  );

  final List<Category> categories;
  final Set<String> hiddenPresetKeys;
  final bool isLoading;
  final bool isSaving;
  final String? errorCode;

  List<Category> get incomeCategories => categories
      .where((c) => c.type == CategoryType.income)
      .toList();
  List<Category> get expenseCategories => categories
      .where((c) => c.type == CategoryType.expense)
      .toList();
  List<Category> get savingsCategories => categories
      .where((c) => c.type == CategoryType.savings)
      .toList();

  /// Replacement candidates for deleting [category]: same-type
  /// categories except itself, ordered by name.
  List<Category> moveTargetsFor(Category category) {
    final sameType = categories
        .where((c) => c.type == category.type && c.id != category.id)
        .toList();
    sameType.sort((a, b) => a.name.compareTo(b.name));
    return sameType;
  }

  CategoriesState copyWith({
    List<Category>? categories,
    Set<String>? hiddenPresetKeys,
    bool? isLoading,
    bool? isSaving,
    String? errorCode,
    bool clearError = false,
  }) => CategoriesState(
    categories: categories ?? this.categories,
    hiddenPresetKeys: hiddenPresetKeys ?? this.hiddenPresetKeys,
    isLoading: isLoading ?? this.isLoading,
    isSaving: isSaving ?? this.isSaving,
    errorCode: clearError ? null : (errorCode ?? this.errorCode),
  );

  @override
  List<Object?> get props => <Object?>[
    categories,
    hiddenPresetKeys,
    isLoading,
    isSaving,
    errorCode,
  ];
}
