import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../../../domain/entities/category.dart';
import '../../../../domain/repositories/category_repository.dart';
import '../../../transactions/presentation/widgets/pinned_category_presets.dart';
import 'categories_state.dart';

/// Owns category state: loading, adding, editing, deleting, and managing
/// hidden quick-pick preset keys so Settings, Add Transaction, Recurring,
/// Transactions, and Statistics all share one source of truth.
class CategoriesCubit extends Cubit<CategoriesState> {
  CategoriesCubit(this._repository) : super(CategoriesState.initial());

  final CategoryRepository _repository;

  Future<void> load() async {
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      final categories = await _repository.getAllCategories();
      final hiddenPresets = HiddenPresetCategoriesStore.load();
      emit(
        state.copyWith(
          categories: categories,
          hiddenPresetKeys: hiddenPresets,
          isLoading: false,
        ),
      );
    } on Failure catch (failure) {
      emit(state.copyWith(isLoading: false, errorCode: failure.message));
    } catch (_) {
      emit(state.copyWith(isLoading: false, errorCode: 'error_generic'));
    }
  }

  Future<bool> addCategory({
    required String name,
    required CategoryType type,
    required String icon,
    required int color,
  }) async {
    emit(state.copyWith(isSaving: true, clearError: true));
    try {
      await _repository.addCategory(
        name: name,
        type: type,
        icon: icon,
        color: color,
      );
      await _reload();
      return true;
    } on Failure catch (failure) {
      emit(state.copyWith(isSaving: false, errorCode: failure.message));
      return false;
    } catch (_) {
      emit(state.copyWith(isSaving: false, errorCode: 'error_generic'));
      return false;
    }
  }

  /// Ensures a category with [name] and [type] exists in the database
  /// (creating it from preset metadata if needed) and returns it.
  Future<Category?> ensurePresetCategory({
    required String name,
    required CategoryType type,
    required String icon,
    required int color,
  }) async {
    final normalized = name.trim().toLowerCase();
    final existing = state.categories
        .where(
          (Category c) =>
              c.type == type && c.name.trim().toLowerCase() == normalized,
        )
        .firstOrNull;
    if (existing != null) return existing;

    final ok = await addCategory(
      name: name,
      type: type,
      icon: icon,
      color: color,
    );
    if (!ok) return null;
    return state.categories
        .where(
          (Category c) =>
              c.type == type && c.name.trim().toLowerCase() == normalized,
        )
        .firstOrNull;
  }

  Future<bool> updateCategory({
    required int id,
    required String name,
    required String icon,
    required int color,
  }) async {
    emit(state.copyWith(isSaving: true, clearError: true));
    try {
      await _repository.updateCategory(
        id: id,
        name: name,
        icon: icon,
        color: color,
      );
      await _reload();
      return true;
    } on Failure catch (failure) {
      emit(state.copyWith(isSaving: false, errorCode: failure.message));
      return false;
    } catch (_) {
      emit(state.copyWith(isSaving: false, errorCode: 'error_generic'));
      return false;
    }
  }

  Future<bool> deleteCategory(int id, {int? moveTransactionsToId}) async {
    emit(state.copyWith(isSaving: true, clearError: true));
    try {
      await _repository.deleteCategory(
        id,
        moveTransactionsToId: moveTransactionsToId,
      );
      await _reload();
      return true;
    } on Failure catch (failure) {
      emit(state.copyWith(isSaving: false, errorCode: failure.message));
      return false;
    } catch (_) {
      emit(state.copyWith(isSaving: false, errorCode: 'error_generic'));
      return false;
    }
  }

  /// Persists [presetKey] as hidden and updates live state across screens.
  Future<void> hidePreset(String presetKey) async {
    await HiddenPresetCategoriesStore.hide(presetKey);
    final updated = Set<String>.of(state.hiddenPresetKeys)..add(presetKey);
    emit(state.copyWith(hiddenPresetKeys: updated));
  }

  /// Restores all previously hidden quick-pick preset categories.
  Future<void> restoreHiddenPresets() async {
    await HiddenPresetCategoriesStore.clear();
    emit(state.copyWith(hiddenPresetKeys: const <String>{}));
  }

  /// Read-only reload without flashing the loading spinner.
  Future<void> refresh() async {
    try {
      final categories = await _repository.getAllCategories();
      final hiddenPresets = HiddenPresetCategoriesStore.load();
      emit(
        state.copyWith(
          categories: categories,
          hiddenPresetKeys: hiddenPresets,
        ),
      );
    } on Failure catch (failure) {
      emit(state.copyWith(errorCode: failure.message));
    } catch (_) {
      emit(state.copyWith(errorCode: 'error_generic'));
    }
  }

  Future<void> _reload() async {
    final categories = await _repository.getAllCategories();
    final hiddenPresets = HiddenPresetCategoriesStore.load();
    emit(
      state.copyWith(
        categories: categories,
        hiddenPresetKeys: hiddenPresets,
        isSaving: false,
      ),
    );
  }

  void clearError() => emit(state.copyWith(clearError: true));
}
