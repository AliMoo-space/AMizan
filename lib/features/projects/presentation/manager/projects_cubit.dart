import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../domain/entities/project.dart';
import '../../domain/entities/project_entry.dart';
import '../../domain/entities/project_summary.dart';
import '../../domain/usecases/add_project_entry.dart';
import '../../domain/usecases/add_project_member.dart';
import '../../domain/usecases/close_project.dart';
import '../../domain/usecases/create_project.dart';
import '../../domain/usecases/delete_project.dart';
import '../../domain/usecases/delete_project_entry.dart';
import '../../domain/usecases/delete_project_member.dart';
import '../../domain/usecases/get_project_details.dart';
import '../../domain/usecases/get_projects_overview.dart';
import '../../domain/usecases/transfer_project_funds.dart';
import '../../domain/usecases/update_project.dart';
import '../../domain/usecases/update_project_member.dart';
import 'projects_state.dart';

/// Cubit managing open project cycles, active project switching, team
/// members, project movements, personal transfers, and closing settlements.
///
/// Depends strictly on domain use cases.
class ProjectsCubit extends Cubit<ProjectsState> {
  ProjectsCubit({
    required GetProjectsOverview getProjectsOverview,
    required GetProjectDetails getProjectDetails,
    required CreateProject createProject,
    required UpdateProject updateProject,
    required DeleteProject deleteProject,
    required AddProjectMember addProjectMember,
    required UpdateProjectMember updateProjectMember,
    required DeleteProjectMember deleteProjectMember,
    required AddProjectEntry addProjectEntry,
    required DeleteProjectEntry deleteProjectEntry,
    required TransferProjectFunds transferProjectFunds,
    required CloseProject closeProject,
  }) : _getProjectsOverview = getProjectsOverview,
       _getProjectDetails = getProjectDetails,
       _createProject = createProject,
       _updateProject = updateProject,
       _deleteProject = deleteProject,
       _addProjectMember = addProjectMember,
       _updateProjectMember = updateProjectMember,
       _deleteProjectMember = deleteProjectMember,
       _addProjectEntry = addProjectEntry,
       _deleteProjectEntry = deleteProjectEntry,
       _transferProjectFunds = transferProjectFunds,
       _closeProject = closeProject,
       super(ProjectsState.initial());

  final GetProjectsOverview _getProjectsOverview;
  final GetProjectDetails _getProjectDetails;
  final CreateProject _createProject;
  final UpdateProject _updateProject;
  final DeleteProject _deleteProject;
  final AddProjectMember _addProjectMember;
  final UpdateProjectMember _updateProjectMember;
  final DeleteProjectMember _deleteProjectMember;
  final AddProjectEntry _addProjectEntry;
  final DeleteProjectEntry _deleteProjectEntry;
  final TransferProjectFunds _transferProjectFunds;
  final CloseProject _closeProject;

  Future<void> load({int? selectProjectId}) async {
    emit(state.copyWith(isLoading: true, clearError: true));
    await _reloadInternal(
      preferredProjectId: selectProjectId,
      showSpinner: true,
    );
  }

  Future<void> refresh() async {
    await _reloadInternal(showSpinner: false);
  }

  Future<void> selectProject(int projectId) async {
    emit(
      state.copyWith(
        selectedProjectId: projectId,
        isLoadingDetails: true,
        clearError: true,
      ),
    );
    try {
      final details = await _getProjectDetails(projectId);
      emit(
        state.copyWith(
          selectedProjectId: projectId,
          selectedDetails: details,
          isLoadingDetails: false,
        ),
      );
    } on Failure catch (failure) {
      emit(
        state.copyWith(isLoadingDetails: false, errorCode: failure.message),
      );
    } catch (_) {
      emit(
        state.copyWith(isLoadingDetails: false, errorCode: 'error_generic'),
      );
    }
  }

  Future<Project?> createProject({
    required String name,
    String? clientName,
    int? targetAmountMinor,
    required DateTime startDate,
    String? notes,
  }) async {
    emit(state.copyWith(isSaving: true, clearError: true));
    try {
      final created = await _createProject(
        name: name,
        clientName: clientName,
        targetAmountMinor: targetAmountMinor,
        startDate: startDate,
        notes: notes,
      );
      await _reloadInternal(
        preferredProjectId: created.id,
        showSpinner: false,
      );
      emit(state.copyWith(isSaving: false));
      return created;
    } on Failure catch (failure) {
      emit(state.copyWith(isSaving: false, errorCode: failure.message));
      return null;
    } catch (_) {
      emit(state.copyWith(isSaving: false, errorCode: 'error_generic'));
      return null;
    }
  }

  Future<bool> updateProject({
    required int id,
    required String name,
    String? clientName,
    int? targetAmountMinor,
    required DateTime startDate,
    String? notes,
  }) async {
    return _runMutation(() async {
      await _updateProject(
        id: id,
        name: name,
        clientName: clientName,
        targetAmountMinor: targetAmountMinor,
        startDate: startDate,
        notes: notes,
      );
      await _reloadInternal(preferredProjectId: id, showSpinner: false);
    });
  }

  Future<bool> deleteProject(int projectId) async {
    return _runMutation(() async {
      await _deleteProject(projectId);
      final nextPreferred = state.selectedProjectId == projectId
          ? null
          : state.selectedProjectId;
      await _reloadInternal(
        preferredProjectId: nextPreferred,
        showSpinner: false,
      );
    });
  }

  Future<bool> addMember({
    required int projectId,
    required String name,
    String? role,
    int? agreedAmountMinor,
  }) async {
    return _runMutation(() async {
      await _addProjectMember(
        projectId: projectId,
        name: name,
        role: role,
        agreedAmountMinor: agreedAmountMinor,
      );
      await _reloadInternal(preferredProjectId: projectId, showSpinner: false);
    });
  }

  Future<bool> updateMember({
    required int projectId,
    required int memberId,
    required String name,
    String? role,
    int? agreedAmountMinor,
  }) async {
    return _runMutation(() async {
      await _updateProjectMember(
        id: memberId,
        name: name,
        role: role,
        agreedAmountMinor: agreedAmountMinor,
      );
      await _reloadInternal(preferredProjectId: projectId, showSpinner: false);
    });
  }

  Future<bool> deleteMember({
    required int projectId,
    required int memberId,
  }) async {
    return _runMutation(() async {
      await _deleteProjectMember(memberId);
      await _reloadInternal(preferredProjectId: projectId, showSpinner: false);
    });
  }

  Future<bool> addEntry({
    required int projectId,
    required ProjectEntryType type,
    required int amountMinor,
    required String title,
    int? memberId,
    required DateTime date,
    String? notes,
  }) async {
    return _runMutation(() async {
      await _addProjectEntry(
        projectId: projectId,
        type: type,
        amountMinor: amountMinor,
        title: title,
        memberId: memberId,
        date: date,
        notes: notes,
      );
      await _reloadInternal(preferredProjectId: projectId, showSpinner: false);
    });
  }

  Future<bool> deleteEntry({
    required int projectId,
    required int entryId,
  }) async {
    return _runMutation(() async {
      await _deleteProjectEntry(entryId);
      await _reloadInternal(preferredProjectId: projectId, showSpinner: false);
    });
  }

  Future<bool> transferFunds({
    required int projectId,
    required ProjectTransferDestination destination,
    required int amountMinor,
    required String title,
    required String categoryName,
    required DateTime date,
    String? notes,
  }) async {
    return _runMutation(() async {
      await _transferProjectFunds(
        projectId: projectId,
        destination: destination,
        amountMinor: amountMinor,
        title: title,
        categoryName: categoryName,
        date: date,
        notes: notes,
      );
      await _reloadInternal(preferredProjectId: projectId, showSpinner: false);
    });
  }

  Future<bool> closeProject({
    required int projectId,
    required DateTime endDate,
    int transferToMonthlyMinor = 0,
    int transferToSavingsMinor = 0,
    required String transferTitle,
    required String categoryName,
    String? notes,
  }) async {
    return _runMutation(() async {
      await _closeProject(
        projectId: projectId,
        endDate: endDate,
        transferToMonthlyMinor: transferToMonthlyMinor,
        transferToSavingsMinor: transferToSavingsMinor,
        transferTitle: transferTitle,
        categoryName: categoryName,
        notes: notes,
      );
      await _reloadInternal(preferredProjectId: projectId, showSpinner: false);
    });
  }

  void clearError() => emit(state.copyWith(clearError: true));

  Future<bool> _runMutation(Future<void> Function() action) async {
    emit(state.copyWith(isSaving: true, clearError: true));
    try {
      await action();
      emit(state.copyWith(isSaving: false));
      return true;
    } on Failure catch (failure) {
      emit(state.copyWith(isSaving: false, errorCode: failure.message));
      return false;
    } catch (_) {
      emit(state.copyWith(isSaving: false, errorCode: 'error_generic'));
      return false;
    }
  }

  Future<void> _reloadInternal({
    int? preferredProjectId,
    required bool showSpinner,
  }) async {
    try {
      final overview = await _getProjectsOverview();
      final all = overview.allProjects;
      final candidateId = preferredProjectId ?? state.selectedProjectId;
      final int? resolvedId =
          candidateId != null && all.any((p) => p.project.id == candidateId)
          ? candidateId
          : overview.activeProjects.firstOrNull?.project.id ??
                overview.closedProjects.firstOrNull?.project.id;
      final ProjectDetails? details = resolvedId == null
          ? null
          : await _getProjectDetails(resolvedId);
      emit(
        state.copyWith(
          overview: overview,
          selectedProjectId: resolvedId,
          clearSelectedProject: resolvedId == null,
          selectedDetails: details,
          clearSelectedDetails: details == null,
          isLoading: false,
          isLoadingDetails: false,
        ),
      );
    } on Failure catch (failure) {
      emit(
        state.copyWith(
          isLoading: false,
          isLoadingDetails: false,
          errorCode: failure.message,
        ),
      );
    } catch (_) {
      emit(
        state.copyWith(
          isLoading: false,
          isLoadingDetails: false,
          errorCode: 'error_generic',
        ),
      );
    }
  }
}
