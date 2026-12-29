import 'package:rak_customer/core/domain/entities/page_result.dart';
import 'package:rak_customer/core/domain/failures/failure.dart';
import 'package:rak_customer/core/domain/result.dart';
import 'package:rak_customer/core/domain/session_teardown.dart';
import 'package:rak_customer/core/network/api_client.dart';
import 'package:rak_customer/core/network/json_parsers.dart';
import 'package:rak_customer/features/projects/domain/entities/enquiry_quotation.dart';
import 'package:rak_customer/features/projects/domain/entities/interior_project.dart';
import 'package:rak_customer/features/projects/domain/repositories/project_repository.dart';

class ProjectRemoteRepositoryImpl implements ProjectRepository, SessionScoped {
  ProjectRemoteRepositoryImpl(this._api);

  final ApiClient _api;
  final Map<String, InteriorProject> _projectCache = {};
  final Map<String, Future<Result<InteriorProject>>> _inFlightProject = {};

  @override
  Future<void> clearSession() async {
    _projectCache.clear();
    _inFlightProject.clear();
  }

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
  }) {
    final cached = _projectCache[projectId];
    if (cached != null) {
      return Future.value(Success(cached));
    }
    return _inFlightProject.putIfAbsent(projectId, () async {
      try {
        final raw = await _api.get(
          'project-detail',
          auth: ApiAuthMode.required,
          query: {'projectId': projectId},
        );
        final project = _parseProject(raw as Map<String, dynamic>);
        _projectCache[projectId] = project;
        return Success(project);
      } on Failure catch (failure) {
        return Err(failure);
      } catch (_) {
        return const Err(UnknownFailure());
      } finally {
        _inFlightProject.remove(projectId);
      }
    });
  }

  @override
  Future<Result<List<EnquiryQuotation>>> getEnquiryQuotations({
    required String enqNo,
    String? qid,
    bool? isForwardedToProduction,
  }) async {
    try {
      final raw = await _api.get(
        'get-enquiry-quotations',
        auth: ApiAuthMode.required,
        query: {
          'enqNo': enqNo,
          if (qid != null && qid.isNotEmpty) 'qid': qid,
          if (isForwardedToProduction != null)
            'is_forwarded_to_production': isForwardedToProduction ? '1' : '0',
        },
      );
      final rows = raw is List
          ? JsonParsers.mapList(raw)
          : JsonParsers.mapList(
              (raw as Map<String, dynamic>)['items'] ?? raw['data'],
            );
      return Success(rows.map(_parseQuotation).toList(growable: false));
    } on Failure catch (failure) {
      return Err(failure);
    } catch (_) {
      return const Err(UnknownFailure());
    }
  }

  @override
  Future<Result<void>> approveQuotation({
    required String refNo,
    required String qId,
  }) async {
    try {
      await _api.post(
        'approve-quotation',
        auth: ApiAuthMode.required,
        body: {'refNo': refNo, 'qId': qId},
      );
      return const Success(null);
    } on Failure catch (failure) {
      return Err(failure);
    } catch (_) {
      return const Err(UnknownFailure());
    }
  }

  EnquiryQuotation _parseQuotation(Map<String, dynamic> json) {
    final lineItems = JsonParsers.mapList(json['lineItems'])
        .map(
          (item) => QuotationLineItem(
            itemId: JsonParsers.str(item['itemId']),
            itemCode: JsonParsers.str(item['itemCode']),
            description: JsonParsers.str(item['description']),
            quantity: JsonParsers.str(item['quantity'], '1'),
            unitAmount: JsonParsers.str(item['unitAmount'], '0.00'),
            lineAmount: JsonParsers.str(item['lineAmount'], '0.00'),
            roomName: JsonParsers.nullableStr(item['roomName']),
            uomText: JsonParsers.nullableStr(item['uomText']),
          ),
        )
        .toList(growable: false);
    final approvedRaw = JsonParsers.nullableStr(json['isCustomerApproved']) ??
        JsonParsers.nullableStr(json['is_customer_approved']);
    return EnquiryQuotation(
      quatationId: JsonParsers.str(json['quatationId']),
      invoiceNum: JsonParsers.str(json['invoiceNum']),
      reference: JsonParsers.str(json['reference']),
      customerName: JsonParsers.str(json['customerName']),
      customerId: JsonParsers.str(json['customerId']),
      mailid: JsonParsers.nullableStr(json['mailid']),
      mobile1: JsonParsers.nullableStr(json['mobile1']),
      date: JsonParsers.str(json['date']),
      dueDate: JsonParsers.str(json['dueDate']),
      currencyCode: JsonParsers.str(json['currencyCode'], 'INR'),
      subTotal: JsonParsers.str(json['subTotal'], '0.00'),
      tax: JsonParsers.str(json['tax'], '0.00'),
      total: JsonParsers.str(json['total'], '0.00'),
      paidAmount: JsonParsers.str(json['paidAmount'], '0.00'),
      dueAmount: JsonParsers.str(json['dueAmount'], '0.00'),
      discountPercent: JsonParsers.str(json['discountPercent'], '0'),
      isFinal: JsonParsers.str(json['isFinal']) == '1' ||
          JsonParsers.boolVal(json['isFinal']),
      status: JsonParsers.str(json['status']),
      quotationFile: JsonParsers.nullableStr(json['quotationFile']),
      isCustomerApproved: approvedRaw?.toUpperCase() == 'Y' ||
          JsonParsers.boolVal(json['isCustomerApproved']),
      lineItems: lineItems,
    );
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
