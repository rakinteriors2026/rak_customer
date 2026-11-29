import 'package:rak_customer/core/domain/entities/page_result.dart';
import 'package:rak_customer/core/domain/failures/failure.dart';
import 'package:rak_customer/core/domain/result.dart';
import 'package:rak_customer/core/network/api_client.dart';
import 'package:rak_customer/core/network/json_parsers.dart';
import 'package:rak_customer/features/projects/domain/entities/interior_project.dart';
import 'package:rak_customer/features/projects/domain/repositories/project_repository.dart';

class ProjectRemoteRepositoryImpl implements ProjectRepository {
  ProjectRemoteRepositoryImpl(this._api);

  final ApiClient _api;

  @override
  Future<Result<PageResult<InteriorProject>>> getMyProjects({
    required String accountId,
    String? cursor,
  }) async {
    try {
      final raw = await _api.get(
        'projects',
        auth: ApiAuthMode.required,
        query: {
          'cursor': cursor ?? '0',
          'limit': '20',
        },
      );
      final data = raw as Map<String, dynamic>;
      final items = JsonParsers.mapList(data['items'])
          .map(_parseProject)
          .toList(growable: false);
      return Success(
        PageResult(
          items: items,
          nextCursor: JsonParsers.nullableStr(data['nextCursor']),
        ),
      );
    } on Failure catch (failure) {
      return Err(failure);
    } catch (_) {
      return const Err(UnknownFailure());
    }
  }

  @override
  Future<Result<InteriorProject>> getProject({
    required String accountId,
    required String projectId,
  }) async {
    try {
      final raw = await _api.get(
        'project-detail',
        auth: ApiAuthMode.required,
        query: {'projectId': projectId},
      );
      return Success(_parseProject(raw as Map<String, dynamic>));
    } on Failure catch (failure) {
      return Err(failure);
    } catch (_) {
      return const Err(UnknownFailure());
    }
  }

  InteriorProject _parseProject(Map<String, dynamic> json) {
    final milestones = JsonParsers.mapList(json['milestones'])
        .map(
          (m) => ProjectMilestone(
            id: JsonParsers.str(m['id']),
            title: JsonParsers.str(m['title']),
            state: JsonParsers.str(m['state']),
            sortIndex: JsonParsers.intVal(m['sortIndex']),
            plannedAt: JsonParsers.nullableDateTime(m['plannedAt']),
            completedAt: JsonParsers.nullableDateTime(m['completedAt']),
            note: JsonParsers.nullableStr(m['note']),
          ),
        )
        .toList(growable: false);
    return InteriorProject(
      id: JsonParsers.str(json['id']),
      name: JsonParsers.str(json['name']),
      siteLabel: JsonParsers.str(json['siteLabel']),
      phaseCode: JsonParsers.str(json['phaseCode']),
      phaseLabel: JsonParsers.str(json['phaseLabel']),
      progressPercent: JsonParsers.nullableInt(json['progressPercent']),
      targetHandoverAt: JsonParsers.nullableDateTime(json['targetHandoverAt']),
      forecastHandoverAt:
          JsonParsers.nullableDateTime(json['forecastHandoverAt']),
      updatedAt: JsonParsers.dateTime(json['updatedAt']),
      milestones: milestones,
    );
  }
}
