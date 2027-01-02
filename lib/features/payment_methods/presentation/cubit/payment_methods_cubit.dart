import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../../../domain/entities/payment_method.dart';
import '../../../../domain/repositories/payment_method_repository.dart';
import 'payment_methods_state.dart';

/// Owns payment-method state: loading, adding, editing and
/// enabling/disabling. Methods are disabled rather than deleted so
/// old transactions keep their link.
class PaymentMethodsCubit extends Cubit<PaymentMethodsState> {
  PaymentMethodsCubit(this._repository)
    : super(PaymentMethodsState.initial());

  final PaymentMethodRepository _repository;

  Future<void> load() async {
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      final methods = await _repository.getAllPaymentMethods();
      emit(state.copyWith(methods: methods, isLoading: false));
    } on Failure catch (failure) {
      emit(state.copyWith(isLoading: false, errorCode: failure.message));
    } catch (_) {
      emit(state.copyWith(isLoading: false, errorCode: 'error_generic'));
    }
  }

  Future<bool> addPaymentMethod({
    required String name,
    required PaymentMethodType type,
  }) async {
    emit(state.copyWith(isSaving: true, clearError: true));
    try {
      await _repository.addPaymentMethod(name: name, type: type);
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

  Future<bool> updatePaymentMethod({
    required int id,
    required String name,
    required PaymentMethodType type,
  }) async {
    emit(state.copyWith(isSaving: true, clearError: true));
    try {
      await _repository.updatePaymentMethod(
        id: id,
        name: name,
        type: type,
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

  Future<bool> setActive(int id, bool isActive) async {
    emit(state.copyWith(isSaving: true, clearError: true));
    try {
      await _repository.setPaymentMethodActive(id, isActive);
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

  Future<bool> deletePaymentMethod(int id, {int? reassignToId}) async {
    emit(state.copyWith(isSaving: true, clearError: true));
    try {
      await _repository.deletePaymentMethod(id, reassignToId: reassignToId);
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

  /// Read-only reload without flashing the loading spinner.
  Future<void> refresh() async {
    try {
      final methods = await _repository.getAllPaymentMethods();
      emit(state.copyWith(methods: methods));
    } on Failure catch (failure) {
      emit(state.copyWith(errorCode: failure.message));
    } catch (_) {
      emit(state.copyWith(errorCode: 'error_generic'));
    }
  }

  Future<void> _reload() async {
    final methods = await _repository.getAllPaymentMethods();
    emit(state.copyWith(methods: methods, isSaving: false));
  }

  void clearError() => emit(state.copyWith(clearError: true));
}
