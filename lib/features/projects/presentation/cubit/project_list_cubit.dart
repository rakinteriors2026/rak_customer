import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rak_customer/features/projects/domain/entities/interior_project.dart';
import 'package:rak_customer/features/projects/domain/usecases/get_my_projects.dart';

sealed class ProjectListState {
  const ProjectListState();
}

class ProjectListLoading extends ProjectListState {
  const ProjectListLoading();
}

class ProjectListEmpty extends ProjectListState {
  const ProjectListEmpty();
}

class ProjectListLoaded extends ProjectListState {
  const ProjectListLoaded(this.projects);
  final List<InteriorProject> projects;
}

class ProjectListError extends ProjectListState {
  const ProjectListError(this.message);
  final String message;
}

class ProjectListCubit extends Cubit<ProjectListState> {
  ProjectListCubit({required GetMyProjects getMyProjects})
    : _getMyProjects = getMyProjects,
      super(const ProjectListLoading());

  final GetMyProjects _getMyProjects;
  bool _isLoading = false;
  String? _attemptedAccountId;

  Future<void> load(String accountId, {bool forceRefresh = false}) async {
    if (_isLoading) return;
    if (!forceRefresh && _attemptedAccountId == accountId) {
      return;
    }
    _isLoading = true;
    _attemptedAccountId = accountId;
    try {
      emit(const ProjectListLoading());
      final result = await _getMyProjects(accountId: accountId);
      if (isClosed) return;
      result.fold(
        onSuccess: (page) {
          emit(
            page.isEmpty
                ? const ProjectListEmpty()
                : ProjectListLoaded(page.items),
          );
        },
        onFailure: (failure) => emit(ProjectListError(failure.message)),
      );
    } finally {
      _isLoading = false;
    }
  }
}
