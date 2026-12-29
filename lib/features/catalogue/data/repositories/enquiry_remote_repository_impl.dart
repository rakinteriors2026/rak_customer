import 'package:rak_customer/core/domain/failures/failure.dart';
import 'package:rak_customer/core/domain/result.dart';
import 'package:rak_customer/core/domain/session_teardown.dart';
import 'package:rak_customer/core/network/api_client.dart';
import 'package:rak_customer/core/network/json_parsers.dart';
import 'package:rak_customer/features/catalogue/data/datasources/enquiry_local_datasource.dart';
import 'package:rak_customer/features/catalogue/domain/entities/product_enquiry.dart';
import 'package:rak_customer/features/catalogue/domain/repositories/enquiry_repository.dart';

class EnquiryRemoteRepositoryImpl implements EnquiryRepository, SessionScoped {
  EnquiryRemoteRepositoryImpl({
    required ApiClient api,
    required EnquiryLocalDatasource localFallback,
  }) : _api = api,
       _localFallback = localFallback;

  final ApiClient _api;
  final EnquiryLocalDatasource _localFallback;
  final Map<String, List<ProductEnquiry>> _listCache = {};
  final Map<String, Future<Result<List<ProductEnquiry>>>> _listInFlight = {};
  final Map<String, ProductEnquiry> _detailCache = {};
  final Map<String, Future<Result<ProductEnquiry>>> _detailInFlight = {};

  @override
  Future<void> clearSession() async {
    _listCache.clear();
    _detailCache.clear();
  }

  @override
  Future<Result<ProductEnquiry>> submitEnquiry({
    required String message,
    String? productId,
    String? accountId,
  }) async {
    try {
      final raw = await _api.post(
        'submit-enquiry',
        auth: ApiAuthMode.optional,
        body: {
          'message': message,
          'productId': ?productId,
        },
      );
      final data = raw as Map<String, dynamic>;
      final enquiry = _parseEnquiry(
        data,
        fallbackMessage: message,
        fallbackAccountId: accountId,
        fallbackProductId: productId,
      );
      _detailCache[enquiry.id] = enquiry;
      _listCache.clear();
      await _localFallback.save(enquiry);
      return Success(enquiry);
    } on Failure catch (failure) {
      return Err(failure);
    } catch (_) {
      return const Err(UnknownFailure());
    }
  }

  @override
  Future<Result<ProductEnquiry>> getEnquiry(
    String enquiryId, {
    bool forceRefresh = false,
  }) {
    if (!forceRefresh) {
      final cached = _detailCache[enquiryId];
      if (cached != null) return Future.value(Success(cached));
    }
    return _detailInFlight.putIfAbsent(enquiryId, () async {
      try {
        final raw = await _api.get(
          'enquiry-detail',
          auth: ApiAuthMode.required,
          query: {'enquiryId': enquiryId},
        );
        final enquiry = _parseEnquiry(raw as Map<String, dynamic>);
        _detailCache[enquiryId] = enquiry;
        return Success(enquiry);
      } on Failure catch (failure) {
        return Err(failure);
      } catch (_) {
        return const Err(UnknownFailure());
      } finally {
        _detailInFlight.remove(enquiryId);
      }
    });
  }

  @override
  Future<Result<List<ProductEnquiry>>> listEnquiries({
    String? accountId,
    bool forceRefresh = false,
  }) {
    final key = accountId ?? '';
    if (!forceRefresh) {
      final cached = _listCache[key];
      if (cached != null) return Future.value(Success(cached));
    }
    return _listInFlight.putIfAbsent(key, () async {
      try {
        final raw = await _api.get(
          'enquiries',
          auth: ApiAuthMode.required,
        );
        final data = raw as Map<String, dynamic>;
        final items = JsonParsers.mapList(data['items'])
            .map(_parseEnquiry)
            .toList(growable: false);
        _listCache[key] = items;
        for (final item in items) {
          _detailCache[item.id] = item;
        }
        return Success(items);
      } on Failure catch (failure) {
        return Err(failure);
      } catch (_) {
        return const Err(UnknownFailure());
      } finally {
        _listInFlight.remove(key);
      }
    });
  }

  @override
  Future<Result<ProductEnquiry>> updateStatus({
    required String enquiryId,
    required String status,
    String? note,
  }) async {
    try {
      final isAccept = status == 'accepted';
      final isDecline = status == 'declined';
      if (!isAccept && !isDecline) {
        return Success(
          await _localFallback.updateStatus(
            enquiryId: enquiryId,
            status: status,
          ),
        );
      }
      final trimmedNote = note?.trim();
      final raw = await _api.post(
        isAccept ? 'accept-enquiry' : 'decline-enquiry',
        auth: ApiAuthMode.required,
        body: {
          'enquiryId': enquiryId,
          if (trimmedNote != null && trimmedNote.isNotEmpty)
            isAccept ? 'customerNotes' : 'reason': trimmedNote,
        },
      );
      final updated = _parseEnquiry(raw as Map<String, dynamic>);
      _detailCache[enquiryId] = updated;
      _listCache.clear();
      return Success(updated);
    } on Failure catch (failure) {
      return Err(failure);
    } catch (_) {
      return const Err(UnknownFailure());
    }
  }

  ProductEnquiry _parseEnquiry(
    Map<String, dynamic> data, {
    String fallbackMessage = '',
    String? fallbackAccountId,
    String? fallbackProductId,
  }) {
    return ProductEnquiry(
      id: JsonParsers.str(data['id']),
      message: JsonParsers.str(data['message'], fallbackMessage),
      createdAt: JsonParsers.dateTime(data['createdAt']),
      accountId:
          JsonParsers.nullableStr(data['accountId']) ?? fallbackAccountId,
      productId:
          JsonParsers.nullableStr(data['productId']) ?? fallbackProductId,
      productName: JsonParsers.nullableStr(data['productName']),
      productImage: JsonParsers.nullableStr(data['productImage']),
      status: JsonParsers.str(data['status'], 'pending'),
      quotedAmountMinor: JsonParsers.nullableInt(data['quotedAmountMinor']),
      currency: JsonParsers.str(data['currency'], 'INR'),
      quoteNotes: JsonParsers.nullableStr(data['quoteNotes']),
      customerNotes: JsonParsers.nullableStr(data['customerNotes']),
      respondedAt: JsonParsers.nullableDateTime(data['respondedAt']),
    );
  }
}
