import 'package:rak_customer/core/domain/failures/failure.dart';
import 'package:rak_customer/core/domain/result.dart';
import 'package:rak_customer/core/domain/session_teardown.dart';
import 'package:rak_customer/core/network/api_client.dart';
import 'package:rak_customer/core/network/json_parsers.dart';
import 'package:rak_customer/features/finance/domain/entities/project_finance.dart';
import 'package:rak_customer/features/finance/domain/repositories/finance_repository.dart';

class FinanceRemoteRepositoryImpl implements FinanceRepository, SessionScoped {
  FinanceRemoteRepositoryImpl(this._api);

  final ApiClient _api;
  final Map<String, ProjectFinance?> _cache = {};
  final Set<String> _loaded = {};
  final Map<String, Future<Result<ProjectFinance?>>> _inFlight = {};

  @override
  Future<void> clearSession() async {
    _cache.clear();
    _loaded.clear();
  }

  @override
  Future<Result<ProjectFinance?>> getProjectFinance({
    required String accountId,
    required String projectId,
  }) {
    if (_loaded.contains(projectId)) {
      return Future.value(Success(_cache[projectId]));
    }
    return _inFlight.putIfAbsent(projectId, () async {
      try {
        final raw = await _api.get(
          'project-finance',
          auth: ApiAuthMode.required,
          query: {'projectId': projectId},
        );
        final finance = raw == null
            ? null
            : _parseFinance(raw as Map<String, dynamic>);
        _cache[projectId] = finance;
        _loaded.add(projectId);
        return Success(finance);
      } on Failure catch (failure) {
        return Err(failure);
      } catch (_) {
        return const Err(UnknownFailure());
      } finally {
        _inFlight.remove(projectId);
      }
    });
  }

  ProjectFinance _parseFinance(Map<String, dynamic> json) {
    final currency = JsonParsers.str(json['currency'], 'INR');
    final entries = JsonParsers.mapList(json['entries'])
        .map(
          (e) => LedgerEntry(
            id: JsonParsers.str(e['id']),
            description: JsonParsers.str(e['description']),
            state: JsonParsers.str(e['state'], 'POSTED'),
            amount: JsonParsers.money(e['amount'], defaultCurrency: currency),
            postedAt: JsonParsers.dateTime(e['postedAt']),
          ),
        )
        .toList(growable: false);
    final dueSchedule = JsonParsers.mapList(json['dueSchedule'])
        .map(
          (d) => DueScheduleItem(
            id: JsonParsers.str(d['id']),
            label: JsonParsers.str(d['label']),
            amount: JsonParsers.money(d['amount'], defaultCurrency: currency),
            dueAt: JsonParsers.dateTime(d['dueAt']),
          ),
        )
        .toList(growable: false);
    return ProjectFinance(
      projectId: JsonParsers.str(json['projectId']),
      currency: currency,
      asOf: JsonParsers.dateTime(json['asOf']),
      totalContract: JsonParsers.money(
        json['totalContract'],
        defaultCurrency: currency,
      ),
      approvedVariations: JsonParsers.money(
        json['approvedVariations'],
        defaultCurrency: currency,
      ),
      netReceived: JsonParsers.money(
        json['netReceived'],
        defaultCurrency: currency,
      ),
      outstandingTotal: JsonParsers.money(
        json['outstandingTotal'],
        defaultCurrency: currency,
      ),
      amountCurrentlyDue: JsonParsers.money(
        json['amountCurrentlyDue'],
        defaultCurrency: currency,
      ),
      creditOverpayment: JsonParsers.money(
        json['creditOverpayment'],
        defaultCurrency: currency,
      ),
      entries: entries,
      dueSchedule: dueSchedule,
    );
  }
}
