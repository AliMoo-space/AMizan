import 'package:drift/drift.dart';

import '../../core/errors/failures.dart';
import '../../domain/entities/category.dart' as domain;
import '../../domain/repositories/category_repository.dart';
import '../database/app_database.dart';
import '../database/tables.dart';

/// Drift implementation of [CategoryRepository].
///
/// The app starts with no categories at all: the user creates the
/// categories they need (inline from the transaction form, or from
/// the Categories screen). A category is never deleted while
/// transactions use it: the caller must move those transactions to a
/// replacement category of the same type first, and the move and the
/// delete run in one database transaction.
class CategoryRepositoryImpl implements CategoryRepository {
  CategoryRepositoryImpl(this._db);

  final AppDatabase _db;

  @override
  Future<List<domain.Category>> getAllCategories() async {
    final rows = await (_db.select(_db.categories)
          ..orderBy([
            (Categories c) => OrderingTerm.desc(c.type),
            (Categories c) => OrderingTerm.asc(c.name),
          ]))
        .get();
    return rows.map(_toEntity).toList();
  }

  @override
  Future<List<domain.Category>> getCategoriesByType(domain.CategoryType type) async {
    final rows = await (_db.select(_db.categories)
          ..where((c) => c.type.equals(type.name))
          ..orderBy([(Categories c) => OrderingTerm.asc(c.name)]))
        .get();
    return rows.map(_toEntity).toList();
  }

  @override
  Future<domain.Category?> getCategoryById(int id) async {
    final row = await (_db.select(_db.categories)
          ..where((c) => c.id.equals(id)))
        .getSingleOrNull();
    return row == null ? null : _toEntity(row);
  }

  @override
  Future<domain.Category> addCategory({
    required String name,
    required domain.CategoryType type,
    required String icon,
    required int color,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw const ValidationFailure('category_name_required');
    }
    if (await _existsWithName(trimmed, type)) {
      throw const ValidationFailure('category_already_exists');
    }
    final id = await _db.into(_db.categories).insert(
      CategoriesCompanion.insert(
        name: trimmed,
        type: type.name,
        icon: icon,
        color: color,
      ),
    );
    final created = await getCategoryById(id);
    return created!;
  }

  @override
  Future<domain.Category> updateCategory({
    required int id,
    required String name,
    required String icon,
    required int color,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw const ValidationFailure('category_name_required');
    }
    final existing = await getCategoryById(id);
    if (existing == null) {
      throw const NotFoundFailure('category_not_found');
    }
    if (await _existsWithName(trimmed, existing.type, excludeId: id)) {
      throw const ValidationFailure('category_already_exists');
    }
    await (_db.update(_db.categories)..where((c) => c.id.equals(id))).write(
      CategoriesCompanion(
        name: Value<String>(trimmed),
        icon: Value<String>(icon),
        color: Value<int>(color),
      ),
    );
    final updated = await getCategoryById(id);
    return updated!;
  }

  @override
  Future<void> deleteCategory(int id, {int? moveTransactionsToId}) async {
    final existing = await getCategoryById(id);
    if (existing == null) {
      throw const NotFoundFailure('category_not_found');
    }
    final usedByTransactions = await countTransactionsForCategory(id);
    final usedByRecurring = await countRecurringForCategory(id);
    final hasUsage = usedByTransactions > 0 || usedByRecurring > 0;
    if (hasUsage) {
      if (moveTransactionsToId == null || moveTransactionsToId == id) {
        throw const ValidationFailure('category_has_transactions');
      }
      final target = await getCategoryById(moveTransactionsToId);
      if (target == null || target.type != existing.type) {
        throw const ValidationFailure('category_move_target_invalid');
      }
    }
    await _db.transaction(() async {
      if (usedByTransactions > 0) {
        await (_db.update(_db.transactions)
              ..where((t) => t.categoryId.equals(id)))
            .write(
              TransactionsCompanion(
                categoryId: Value<int>(moveTransactionsToId!),
              ),
            );
      }
      if (usedByRecurring > 0) {
        await (_db.update(_db.recurringTransactions)
              ..where((r) => r.categoryId.equals(id)))
            .write(
              RecurringTransactionsCompanion(
                categoryId: Value<int>(moveTransactionsToId!),
              ),
            );
      }
      await (_db.delete(_db.categories)..where((c) => c.id.equals(id))).go();
    });
  }

  @override
  Future<int> countTransactionsForCategory(int categoryId) async {
    final rows = await (_db.select(_db.transactions)
          ..where((t) => t.categoryId.equals(categoryId)))
        .get();
    return rows.length;
  }

  @override
  Future<int> countRecurringForCategory(int categoryId) async {
    final rows = await (_db.select(_db.recurringTransactions)
          ..where((r) => r.categoryId.equals(categoryId)))
        .get();
    return rows.length;
  }

  /// Case-insensitive duplicate check within one type.
  Future<bool> _existsWithName(
    String name,
    domain.CategoryType type, {
    int? excludeId,
  }) async {
    final rows = await (_db.select(_db.categories)
          ..where((c) => c.type.equals(type.name)))
        .get();
    final wanted = name.toLowerCase();
    return rows.any(
      (row) =>
          row.name.toLowerCase() == wanted &&
          (excludeId == null || row.id != excludeId),
    );
  }

  domain.Category _toEntity(Category row) => domain.Category(
    id: row.id,
    name: row.name,
    type: switch (row.type) {
      'income' => domain.CategoryType.income,
      'savings' => domain.CategoryType.savings,
      _ => domain.CategoryType.expense,
    },
    icon: row.icon,
    color: row.color,
    isDefault: row.isDefault,
    createdAt: row.createdAt,
  );
}
