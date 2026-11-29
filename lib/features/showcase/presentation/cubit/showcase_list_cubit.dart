import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rak_customer/features/showcase/domain/entities/showcase_project.dart';
import 'package:rak_customer/features/showcase/domain/usecases/get_showcase_projects.dart';

sealed class ShowcaseListState {
  const ShowcaseListState();
}

class ShowcaseListLoading extends ShowcaseListState {
  const ShowcaseListLoading();
}

class ShowcaseListLoaded extends ShowcaseListState {
  const ShowcaseListLoaded(this.projects);
  final List<ShowcaseProject> projects;
}

class ShowcaseListError extends ShowcaseListState {
  const ShowcaseListError(this.message);
  final String message;
}

class ShowcaseListCubit extends Cubit<ShowcaseListState> {
  ShowcaseListCubit({required GetShowcaseProjects getShowcaseProjects})
    : _getShowcaseProjects = getShowcaseProjects,
      super(const ShowcaseListLoading());

  final GetShowcaseProjects _getShowcaseProjects;
  bool _isLoading = false;
  bool _attempted = false;

  Future<void> load({bool forceRefresh = false}) async {
    if (_isLoading) return;
    if (_attempted && !forceRefresh) return;
    _isLoading = true;
    _attempted = true;
    try {
      emit(const ShowcaseListLoading());
      final result = await _getShowcaseProjects();
      if (isClosed) return;
      emit(
        result.fold(
          onSuccess: ShowcaseListLoaded.new,
          onFailure: (failure) => ShowcaseListError(failure.message),
        ),
      );
    } finally {
      _isLoading = false;
    }
  }
}
