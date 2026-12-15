import '../entities/category.dart';

/// Abstract store for categories. The app starts with no
/// categories: the user creates them. A category is never silently
/// deleted while transactions still use it.
abstract class CategoryRepository {
  /// All categories, income first then expense, ordered by name.
  Future<List<Category>> getAllCategories();

  /// Categories of one type, ordered by name.
  Future<List<Category>> getCategoriesByType(CategoryType type);

  Future<Category?> getCategoryById(int id);

  /// Adds a category. Fails with [ValidationFailure] when the name is
  /// empty or a category with the same name already exists for the
  /// type.
  Future<Category> addCategory({
    required String name,
    required CategoryType type,
    required String icon,
    required int color,
  });

  /// Updates a category's name, icon and color (the type never
  /// changes: a category cannot switch between income and expense).
  Future<Category> updateCategory({
    required int id,
    required String name,
    required String icon,
    required int color,
  });

  /// Deletes a category. When transactions or recurring rules still use
  /// it, they must be moved first: pass [moveTransactionsToId] (a
  /// category of the same type) and the move and the delete happen in
  /// one database transaction. Fails with [ValidationFailure] when
  /// usages exist and no replacement is given.
  Future<void> deleteCategory(int id, {int? moveTransactionsToId});

  /// How many transactions currently use this category.
  Future<int> countTransactionsForCategory(int categoryId);

  /// How many recurring transaction rules currently use this category.
  Future<int> countRecurringForCategory(int categoryId);
}
