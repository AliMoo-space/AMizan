import 'package:equatable/equatable.dart';

import '../../domain/entities/project_summary.dart';

class ProjectsState extends Equatable {
  const ProjectsState({
    required this.overview,
    this.selectedProjectId,
    this.selectedDetails,
    this.isLoading = false,
    this.isLoadingDetails = false,
    this.isSaving = false,
    this.errorCode,
  });

  factory ProjectsState.initial() => const ProjectsState(
    overview: ProjectsOverview(
      activeProjects: <ProjectSummary>[],
      closedProjects: <ProjectSummary>[],
    ),
    isLoading: true,
  );

  final ProjectsOverview overview;
  final int? selectedProjectId;
  final ProjectDetails? selectedDetails;
  final bool isLoading;
  final bool isLoadingDetails;
  final bool isSaving;
  final String? errorCode;

  List<ProjectSummary> get activeProjects => overview.activeProjects;
  List<ProjectSummary> get closedProjects => overview.closedProjects;
  List<ProjectSummary> get allProjects => overview.allProjects;

  ProjectsState copyWith({
    ProjectsOverview? overview,
    int? selectedProjectId,
    bool clearSelectedProject = false,
    ProjectDetails? selectedDetails,
    bool clearSelectedDetails = false,
    bool? isLoading,
    bool? isLoadingDetails,
    bool? isSaving,
    String? errorCode,
    bool clearError = false,
  }) => ProjectsState(
    overview: overview ?? this.overview,
    selectedProjectId: clearSelectedProject
        ? null
        : (selectedProjectId ?? this.selectedProjectId),
    selectedDetails: clearSelectedDetails
        ? null
        : (selectedDetails ?? this.selectedDetails),
    isLoading: isLoading ?? this.isLoading,
    isLoadingDetails: isLoadingDetails ?? this.isLoadingDetails,
    isSaving: isSaving ?? this.isSaving,
    errorCode: clearError ? null : (errorCode ?? this.errorCode),
  );

  @override
  List<Object?> get props => <Object?>[
    overview,
    selectedProjectId,
    selectedDetails,
    isLoading,
    isLoadingDetails,
    isSaving,
    errorCode,
  ];
}
