import 'package:rak_customer/core/domain/failures/failure.dart';
import 'package:rak_customer/core/domain/result.dart';
import 'package:rak_customer/core/domain/session_teardown.dart';
import 'package:rak_customer/core/network/api_client.dart';
import 'package:rak_customer/core/network/json_parsers.dart';
import 'package:rak_customer/features/support/domain/entities/support_query.dart';
import 'package:rak_customer/features/support/domain/repositories/support_repository.dart';

class SupportRemoteRepositoryImpl implements SupportRepository, SessionScoped {
  SupportRemoteRepositoryImpl(this._api);

  final ApiClient _api;
  final Map<String, List<SupportQuery>> _queriesCache = {};
  final Map<String, Future<Result<List<SupportQuery>>>> _queriesInFlight = {};
  final Map<String, SupportContexts> _contextsCache = {};
  final Map<String, Future<Result<SupportContexts>>> _contextsInFlight = {};
  final Map<String, SupportQuery> _detailCache = {};
  final Map<String, Future<Result<SupportQuery>>> _detailInFlight = {};

  @override
  Future<void> clearSession() async {
    _queriesCache.clear();
    _contextsCache.clear();
    _detailCache.clear();
  }

  @override
  Future<Result<List<SupportQuery>>> getQueries(String accountId) {
    final cached = _queriesCache[accountId];
    if (cached != null) return Future.value(Success(cached));
    return _queriesInFlight.putIfAbsent(accountId, () async {
      try {
        final raw = await _api.get(
          'support-queries',
          auth: ApiAuthMode.required,
        );
        final data = raw as Map<String, dynamic>;
        final items = JsonParsers.mapList(data['items'])
            .map(_parseQuery)
            .toList(growable: false);
        _queriesCache[accountId] = items;
        return Success(items);
      } on Failure catch (failure) {
        return Err(failure);
      } catch (_) {
        return const Err(UnknownFailure());
      } finally {
        _queriesInFlight.remove(accountId);
      }
    });
  }

  @override
  Future<Result<SupportQuery>> getQuery({
    required String accountId,
    required String queryId,
  }) {
    final cached = _detailCache[queryId];
    if (cached != null) return Future.value(Success(cached));
    return _detailInFlight.putIfAbsent(queryId, () async {
      try {
        final raw = await _api.get(
          'support-query-detail',
          auth: ApiAuthMode.required,
          query: {'queryId': queryId},
        );
        final query = _parseQuery(raw as Map<String, dynamic>);
        _detailCache[queryId] = query;
        return Success(query);
      } on Failure catch (failure) {
        return Err(failure);
      } catch (_) {
        return const Err(UnknownFailure());
      } finally {
        _detailInFlight.remove(queryId);
      }
    });
  }

  @override
  Future<Result<SupportContexts>> getContexts(String accountId) {
    final cached = _contextsCache[accountId];
    if (cached != null) return Future.value(Success(cached));
    return _contextsInFlight.putIfAbsent(accountId, () async {
      try {
        final raw = await _api.get(
          'support-contexts',
          auth: ApiAuthMode.required,
        );
        final data = raw as Map<String, dynamic>;
        final options = JsonParsers.mapList(data['options']).map((opt) {
          final kind = JsonParsers.str(opt['kind']);
          final id = JsonParsers.str(opt['id']);
          final label = JsonParsers.str(opt['label']);
          return kind == 'order'
              ? SupportContextOption.order(id: id, label: label)
              : SupportContextOption.project(id: id, label: label);
        }).toList(growable: false);
        final contexts = SupportContexts(options: options);
        _contextsCache[accountId] = contexts;
        return Success(contexts);
      } on Failure catch (failure) {
        return Err(failure);
      } catch (_) {
        return const Err(UnknownFailure());
      } finally {
        _contextsInFlight.remove(accountId);
      }
    });
  }

  @override
  Future<Result<SupportQuery>> createQuery({
    required String accountId,
    required String subject,
    required String message,
    String? projectId,
    String? orderId,
  }) async {
    try {
      final raw = await _api.post(
        'create-support-query',
        auth: ApiAuthMode.required,
        body: {
          'subject': subject,
          'message': message,
          'projectId': ?projectId,
          'orderId': ?orderId,
        },
      );
      final query = _parseQuery(raw as Map<String, dynamic>);
      _detailCache[query.id] = query;
      _queriesCache.remove(accountId);
      _contextsCache.remove(accountId);
      return Success(query);
    } on Failure catch (failure) {
      return Err(failure);
    } catch (_) {
      return const Err(UnknownFailure());
    }
  }

  @override
  Future<Result<SupportQuery>> updateStatus({
    required String accountId,
    required String queryId,
    required String status,
  }) async {
    if (status != 'closed') {
      return const Err(
        ServiceUnavailableFailure('Ticket status updates are managed by support.'),
      );
    }
    try {
      final raw = await _api.post(
        'close-support-query',
        auth: ApiAuthMode.required,
        body: {'queryId': queryId},
      );
      final updated = _parseQuery(raw as Map<String, dynamic>);
      _detailCache[queryId] = updated;
      _queriesCache.remove(accountId);
      return Success(updated);
    } on Failure catch (failure) {
      return Err(failure);
    } catch (_) {
      return const Err(UnknownFailure());
    }
  }

  SupportQuery _parseQuery(Map<String, dynamic> json) {
    final replies = JsonParsers.mapList(json['replies'])
        .map(
          (r) => SupportReply(
            id: JsonParsers.str(r['id']),
            author: JsonParsers.str(r['author'], 'consultant'),
            authorName: JsonParsers.str(r['authorName'], 'RAK Support'),
            message: JsonParsers.str(r['message']),
            createdAt: JsonParsers.dateTime(r['createdAt']),
          ),
        )
        .toList(growable: false);
    return SupportQuery(
      id: JsonParsers.str(json['id']),
      accountId: JsonParsers.str(json['accountId']),
      projectId: JsonParsers.nullableStr(json['projectId']),
      orderId: JsonParsers.nullableStr(json['orderId']),
      subject: JsonParsers.str(json['subject']),
      message: JsonParsers.str(json['message']),
      status: JsonParsers.str(json['status'], 'open'),
      queueLabel: JsonParsers.nullableStr(json['queueLabel']),
      createdAt: JsonParsers.dateTime(json['createdAt']),
      replies: replies,
    );
  }
}
