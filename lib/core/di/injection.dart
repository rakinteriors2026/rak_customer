import 'dart:io';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:uuid/uuid.dart';
import 'package:rak_customer/core/config/api_config.dart';
import 'package:rak_customer/core/config/feature_flags.dart';
import 'package:rak_customer/core/data/datasources/asset_access_local_datasource.dart';
import 'package:rak_customer/core/data/db/app_database.dart';
import 'package:rak_customer/core/data/repositories/asset_access_repository_impl.dart';
import 'package:rak_customer/core/di/remote_registrations.dart';
import 'package:rak_customer/core/domain/clock.dart';
import 'package:rak_customer/core/network/api_client.dart';
import 'package:rak_customer/core/domain/session_teardown.dart';
import 'package:rak_customer/core/domain/repositories/asset_access_repository.dart';
import 'package:rak_customer/core/domain/repositories/auth_repository.dart';
import 'package:rak_customer/core/domain/repositories/cart_count_repository.dart';
import 'package:rak_customer/core/domain/repositories/home_project_repository.dart';
import 'package:rak_customer/core/domain/repositories/home_service_repository.dart';
import 'package:rak_customer/core/domain/repositories/home_showcase_repository.dart';
import 'package:rak_customer/core/domain/repositories/shop_branch_repository.dart';
import 'package:rak_customer/core/storage/secure_session_storage.dart';
import 'package:rak_customer/core/storage/session_storage.dart';
import 'package:rak_customer/features/auth/data/datasources/auth_local_datasource.dart';
import 'package:rak_customer/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:rak_customer/features/auth/domain/usecases/delete_account.dart';
import 'package:rak_customer/features/auth/domain/usecases/get_current_session.dart';
import 'package:rak_customer/features/auth/domain/usecases/logout.dart';
import 'package:rak_customer/features/auth/domain/usecases/request_otp.dart';
import 'package:rak_customer/features/auth/domain/usecases/update_profile.dart';
import 'package:rak_customer/features/auth/domain/usecases/verify_otp.dart';
import 'package:rak_customer/features/auth/presentation/cubit/phone_entry_cubit.dart';
import 'package:rak_customer/features/auth/presentation/cubit/session_cubit.dart';
import 'package:rak_customer/features/cart/data/datasources/cart_local_datasource.dart';
import 'package:rak_customer/features/cart/data/datasources/checkout_local_datasource.dart';
import 'package:rak_customer/features/cart/data/repositories/cart_count_repository_impl.dart';
import 'package:rak_customer/features/cart/data/repositories/cart_repository_impl.dart';
import 'package:rak_customer/features/cart/data/repositories/checkout_repository_impl.dart';
import 'package:rak_customer/features/cart/domain/repositories/cart_repository.dart';
import 'package:rak_customer/features/cart/domain/repositories/checkout_repository.dart';
import 'package:rak_customer/features/cart/domain/usecases/add_cart_item.dart';
import 'package:rak_customer/features/cart/domain/usecases/create_razorpay_order.dart';
import 'package:rak_customer/features/cart/domain/usecases/get_cart.dart';
import 'package:rak_customer/features/cart/domain/usecases/get_delivery_address.dart';
import 'package:rak_customer/features/cart/domain/usecases/get_shop_order.dart';
import 'package:rak_customer/features/cart/domain/usecases/list_shop_orders.dart';
import 'package:rak_customer/features/cart/domain/usecases/place_order.dart';
import 'package:rak_customer/features/cart/domain/usecases/update_shop_order_status.dart';
import 'package:rak_customer/features/cart/domain/usecases/save_delivery_address.dart';
import 'package:rak_customer/features/cart/domain/usecases/update_cart_line_quantity.dart';
import 'package:rak_customer/features/cart/domain/usecases/verify_razorpay_payment.dart';
import 'package:rak_customer/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:rak_customer/features/catalogue/data/datasources/catalogue_local_datasource.dart';
import 'package:rak_customer/features/catalogue/data/datasources/enquiry_local_datasource.dart';
import 'package:rak_customer/features/catalogue/data/repositories/catalogue_repository_impl.dart';
import 'package:rak_customer/features/catalogue/data/repositories/enquiry_repository_impl.dart';
import 'package:rak_customer/features/catalogue/data/repositories/shop_branch_repository_impl.dart';
import 'package:rak_customer/features/catalogue/domain/repositories/catalogue_repository.dart';
import 'package:rak_customer/features/catalogue/domain/repositories/enquiry_repository.dart';
import 'package:rak_customer/features/catalogue/domain/usecases/get_categories.dart';
import 'package:rak_customer/features/catalogue/domain/usecases/get_product.dart';
import 'package:rak_customer/features/catalogue/domain/usecases/get_products.dart';
import 'package:rak_customer/features/catalogue/domain/usecases/get_selected_shop_branch.dart';
import 'package:rak_customer/features/catalogue/domain/usecases/is_product_available_at_branch.dart';
import 'package:rak_customer/features/catalogue/domain/usecases/list_shop_branches.dart';
import 'package:rak_customer/features/catalogue/domain/usecases/select_shop_branch.dart';
import 'package:rak_customer/features/catalogue/domain/usecases/get_product_enquiry.dart';
import 'package:rak_customer/features/catalogue/domain/usecases/list_product_enquiries.dart';
import 'package:rak_customer/features/catalogue/domain/usecases/submit_product_enquiry.dart';
import 'package:rak_customer/features/catalogue/domain/usecases/update_enquiry_status.dart';
import 'package:rak_customer/features/designs/data/datasources/designs_local_datasource.dart';
import 'package:rak_customer/features/designs/data/repositories/design_repository_impl.dart';
import 'package:rak_customer/features/designs/domain/repositories/design_repository.dart';
import 'package:rak_customer/features/designs/domain/usecases/get_approved_designs.dart';
import 'package:rak_customer/features/designs/domain/usecases/request_design_access.dart';
import 'package:rak_customer/features/documents/data/datasources/documents_local_datasource.dart';
import 'package:rak_customer/features/documents/data/repositories/document_repository_impl.dart';
import 'package:rak_customer/features/documents/domain/repositories/document_repository.dart';
import 'package:rak_customer/features/documents/domain/usecases/get_project_documents.dart';
import 'package:rak_customer/features/documents/domain/usecases/request_document_access.dart';
import 'package:rak_customer/features/finance/data/datasources/finance_local_datasource.dart';
import 'package:rak_customer/features/finance/data/repositories/finance_repository_impl.dart';
import 'package:rak_customer/features/finance/domain/repositories/finance_repository.dart';
import 'package:rak_customer/features/finance/domain/usecases/get_project_finance.dart';
import 'package:rak_customer/features/catalogue/presentation/cubit/catalogue_cubit.dart';
import 'package:rak_customer/features/catalogue/presentation/cubit/favourites_cubit.dart';
import 'package:rak_customer/features/catalogue/presentation/cubit/product_detail_cubit.dart';
import 'package:rak_customer/features/catalogue/presentation/cubit/shop_branch_cubit.dart';
import 'package:rak_customer/features/notifications/data/datasources/notifications_local_datasource.dart';
import 'package:rak_customer/features/notifications/data/repositories/notification_repository_impl.dart';
import 'package:rak_customer/features/notifications/domain/entities/in_app_notification.dart';
import 'package:rak_customer/features/notifications/domain/repositories/notification_repository.dart';
import 'package:rak_customer/features/notifications/domain/usecases/get_notifications.dart';
import 'package:rak_customer/features/notifications/domain/usecases/mark_notification_read.dart';
import 'package:rak_customer/features/notifications/domain/usecases/recheck_notification_access.dart';
import 'package:rak_customer/features/notifications/domain/usecases/register_device.dart';
import 'package:rak_customer/features/notifications/domain/usecases/unregister_device.dart';
import 'package:rak_customer/features/projects/data/datasources/project_local_datasource.dart';
import 'package:rak_customer/features/projects/data/repositories/home_project_repository_impl.dart';
import 'package:rak_customer/features/projects/data/repositories/project_repository_impl.dart';
import 'package:rak_customer/features/projects/domain/repositories/project_repository.dart';
import 'package:rak_customer/features/projects/domain/usecases/approve_quotation.dart';
import 'package:rak_customer/features/projects/domain/usecases/get_enquiry_quotations.dart';
import 'package:rak_customer/features/projects/domain/usecases/get_my_projects.dart';
import 'package:rak_customer/features/projects/domain/usecases/get_project.dart';
import 'package:rak_customer/features/projects/presentation/approval_book.dart';
import 'package:rak_customer/features/projects/presentation/cubit/project_detail_cubit.dart';
import 'package:rak_customer/features/projects/presentation/cubit/project_list_cubit.dart';
import 'package:rak_customer/features/support/data/datasources/support_local_datasource.dart';
import 'package:rak_customer/features/support/data/repositories/support_repository_impl.dart';
import 'package:rak_customer/features/support/domain/repositories/support_repository.dart';
import 'package:rak_customer/features/support/domain/usecases/create_support_query.dart';
import 'package:rak_customer/features/support/domain/usecases/get_support_contexts.dart';
import 'package:rak_customer/features/support/domain/usecases/get_support_queries.dart';
import 'package:rak_customer/features/support/domain/usecases/get_support_query.dart';
import 'package:rak_customer/features/support/domain/usecases/update_support_status.dart';
import 'package:rak_customer/features/showcase/data/datasources/showcase_local_datasource.dart';
import 'package:rak_customer/features/showcase/data/repositories/home_showcase_repository_impl.dart';
import 'package:rak_customer/features/showcase/data/repositories/showcase_repository_impl.dart';
import 'package:rak_customer/features/showcase/domain/repositories/showcase_repository.dart';
import 'package:rak_customer/features/showcase/domain/usecases/get_showcase_project.dart';
import 'package:rak_customer/features/showcase/domain/usecases/get_showcase_projects.dart';
import 'package:rak_customer/features/showcase/presentation/cubit/showcase_detail_cubit.dart';
import 'package:rak_customer/features/showcase/presentation/cubit/showcase_list_cubit.dart';
import 'package:rak_customer/features/services/data/datasources/service_local_datasource.dart';
import 'package:rak_customer/features/services/data/repositories/home_service_repository_impl.dart';
import 'package:rak_customer/features/services/data/repositories/service_repository_impl.dart';
import 'package:rak_customer/features/services/domain/repositories/service_repository.dart';
import 'package:rak_customer/features/services/domain/usecases/get_service.dart';
import 'package:rak_customer/features/services/domain/usecases/get_services.dart';
import 'package:rak_customer/features/services/presentation/cubit/service_detail_cubit.dart';
import 'package:rak_customer/features/services/presentation/cubit/service_list_cubit.dart';
import 'package:rak_customer/features/updates/data/datasources/updates_local_datasource.dart';
import 'package:rak_customer/features/updates/data/repositories/updates_repository_impl.dart';
import 'package:rak_customer/features/updates/domain/repositories/updates_repository.dart';
import 'package:rak_customer/features/updates/domain/usecases/get_project_updates.dart';
import 'package:rak_customer/features/updates/domain/usecases/request_asset_access.dart';

final sl = GetIt.instance;

bool get _isFlutterTest =>
    !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');

Future<void> configureDependencies({
  AppDatabase? database,
  SessionStorage? sessionStorage,
  Clock clock = const Clock(),
  bool? useRemoteApi,
}) async {
  if (sl.isRegistered<AppDatabase>()) {
    await sl.reset();
  }

  final remoteEnabled =
      useRemoteApi ??
      (ApiConfig.useRemoteApi &&
          database == null &&
          sessionStorage == null &&
          !_isFlutterTest);

  sl.registerSingleton<Clock>(clock);
  sl.registerSingleton<FeatureFlags>(const FeatureFlags());
  // F-07: single owner of session teardown. Account-scoped holders self-register
  // with it below so sign-out / account switch wipes their in-memory state.
  sl.registerSingleton<SessionTeardown>(SessionTeardown());
  sl.registerSingleton<AppDatabase>(
    database ?? AppDatabase(),
    dispose: (db) => db.close(),
  );
  await sl<AppDatabase>().seedIfNeeded();
  sl.registerLazySingleton<SessionStorage>(
    () => sessionStorage ?? SecureSessionStorage(),
  );

  if (remoteEnabled) {
    registerRemoteRepositories(sl);
  }

  sl.registerLazySingleton<AuthLocalDatasource>(
    () => AuthLocalDatasource(db: sl(), clock: sl()),
  );
  if (!remoteEnabled) {
    sl.registerLazySingleton<AuthRepository>(
      () => AuthRepositoryImpl(datasource: sl(), sessionStorage: sl()),
    );
  }
  sl.registerLazySingleton(() => RequestOtp(sl()));
  sl.registerLazySingleton(() => VerifyOtp(sl()));
  sl.registerLazySingleton(() => Logout(sl()));
  sl.registerLazySingleton(() => UpdateProfile(sl()));
  sl.registerLazySingleton(() => DeleteAccount(sl()));
  sl.registerLazySingleton(() => GetCurrentSession(sl()));
  sl.registerFactory(() => PhoneEntryCubit(requestOtp: sl()));

  sl.registerLazySingleton(() => ProjectLocalDatasource(sl()));
  if (!remoteEnabled) {
    sl.registerLazySingleton<ProjectRepository>(
      () => ProjectRepositoryImpl(sl()),
    );
  }
  sl.registerLazySingleton(() => GetMyProjects(sl()));
  sl.registerLazySingleton<HomeProjectRepository>(
    () => HomeProjectRepositoryImpl(sl()),
  );
  sl.registerLazySingleton(() => GetProject(sl()));
  sl.registerLazySingleton(() => GetEnquiryQuotations(sl()));
  sl.registerLazySingleton(() => ApproveQuotation(sl()));
  sl.registerLazySingleton(ApprovalBook.new);
  sl.registerLazySingleton(
    () => ProjectListCubit(getMyProjects: sl()),
    dispose: (cubit) => cubit.close(),
  );
  sl.registerFactory(() => ProjectDetailCubit(getProject: sl()));

  sl.registerLazySingleton(() => CatalogueLocalDatasource(sl()));
  if (!remoteEnabled) {
    sl.registerLazySingleton<CatalogueRepository>(
      () => CatalogueRepositoryImpl(sl()),
    );
  }
  sl.registerLazySingleton(() => GetCategories(sl()));
  sl.registerLazySingleton(() => GetProducts(sl()));
  sl.registerLazySingleton(() => GetProduct(sl()));
  sl.registerLazySingleton(
    () => CatalogueCubit(getCategories: sl(), getProducts: sl()),
    dispose: (cubit) => cubit.close(),
  );
  sl.registerFactory(
    () => ProductDetailCubit(
      getProduct: sl(),
      getCart: sl(),
      cartRepository: sl(),
    ),
  );
  sl.registerLazySingleton(() {
    final cubit = FavouritesCubit(
      wishlistRepository: remoteEnabled ? sl() : null,
    );
    sl<SessionTeardown>().register(cubit);
    return cubit;
  });
  if (!remoteEnabled) {
    sl.registerLazySingleton<ShopBranchRepository>(
      () => ShopBranchRepositoryImpl(),
      dispose: (repo) => (repo as ShopBranchRepositoryImpl).dispose(),
    );
  }
  sl.registerLazySingleton(() => ListShopBranches(sl()));
  sl.registerLazySingleton(() => GetSelectedShopBranch(sl()));
  sl.registerLazySingleton(() => SelectShopBranch(sl()));
  sl.registerLazySingleton(() => IsProductAvailableAtBranch(sl()));
  sl.registerLazySingleton(
    () => ShopBranchCubit(getSelectedShopBranch: sl(), selectShopBranch: sl()),
    dispose: (cubit) => cubit.close(),
  );
  sl.registerLazySingleton(() => EnquiryLocalDatasource(db: sl(), clock: sl()));
  if (!remoteEnabled) {
    sl.registerLazySingleton<EnquiryRepository>(
      () => EnquiryRepositoryImpl(sl()),
    );
  }
  sl.registerLazySingleton(() => SubmitProductEnquiry(sl()));
  sl.registerLazySingleton(() => GetProductEnquiry(sl()));
  sl.registerLazySingleton(() => ListProductEnquiries(sl()));
  sl.registerLazySingleton(() => UpdateEnquiryStatus(sl()));

  sl.registerLazySingleton(() => const ShowcaseLocalDatasource());
  if (!remoteEnabled) {
    sl.registerLazySingleton<ShowcaseRepository>(
      () => ShowcaseRepositoryImpl(sl()),
    );
  }
  sl.registerLazySingleton<HomeShowcaseRepository>(
    () => HomeShowcaseRepositoryImpl(sl()),
  );
  sl.registerLazySingleton(() => GetShowcaseProjects(sl()));
  sl.registerLazySingleton(() => GetShowcaseProject(sl()));
  sl.registerFactory(() => ShowcaseDetailCubit(getShowcaseProject: sl()));
  sl.registerLazySingleton(
    () => ShowcaseListCubit(getShowcaseProjects: sl()),
    dispose: (cubit) => cubit.close(),
  );

  sl.registerLazySingleton(() => const ServiceLocalDatasource());
  if (!remoteEnabled) {
    sl.registerLazySingleton<ServiceRepository>(
      () => ServiceRepositoryImpl(sl()),
    );
  }
  sl.registerLazySingleton<HomeServiceRepository>(
    () => HomeServiceRepositoryImpl(sl()),
  );
  sl.registerLazySingleton(() => GetServices(sl()));
  sl.registerLazySingleton(() => GetService(sl()));
  sl.registerLazySingleton(
    () => ServiceListCubit(getServices: sl()),
    dispose: (cubit) => cubit.close(),
  );
  sl.registerFactory(() => ServiceDetailCubit(getService: sl()));

  sl.registerLazySingleton(() => CartLocalDatasource(sl()));
  if (!remoteEnabled) {
    sl.registerLazySingleton<CartRepository>(() => CartRepositoryImpl(sl()));
  }
  sl.registerLazySingleton<CartCountRepository>(
    () {
      final repository = CartCountRepositoryImpl(sl(), sl());
      sl<SessionTeardown>().register(repository);
      return repository;
    },
    dispose: (repository) => (repository as CartCountRepositoryImpl).close(),
  );
  sl.registerLazySingleton(() => GetCart(sl()));
  sl.registerLazySingleton(() => AddCartItem(sl()));
  sl.registerLazySingleton(() => UpdateCartLineQuantity(sl()));
  sl.registerFactory(
    () => CartCubit(
      getCart: sl(),
      updateCartLineQuantity: sl(),
      shopBranchRepository: sl(),
      cartChanges: sl<CartRepository>().changes,
      getProduct: sl(),
    ),
  );

  sl.registerLazySingleton(
    () => CheckoutLocalDatasource(db: sl(), clock: sl()),
  );
  if (!remoteEnabled) {
    sl.registerLazySingleton<CheckoutRepository>(
      () => CheckoutRepositoryImpl(sl()),
    );
  }
  sl.registerLazySingleton(() => GetDeliveryAddress(sl()));
  sl.registerLazySingleton(() => SaveDeliveryAddress(sl()));
  sl.registerLazySingleton(() => PlaceOrder(sl()));
  sl.registerLazySingleton(() => CreateRazorpayOrder(sl()));
  sl.registerLazySingleton(() => VerifyRazorpayPayment(sl()));
  sl.registerLazySingleton(() => GetShopOrder(sl()));
  sl.registerLazySingleton(() => ListShopOrders(sl()));
  sl.registerLazySingleton(() => UpdateShopOrderStatus(sl()));

  sl.registerLazySingleton(
    () => UpdatesLocalDatasource(db: sl(), assetAccess: sl()),
  );
  if (!remoteEnabled) {
    sl.registerLazySingleton<UpdatesRepository>(
      () => UpdatesRepositoryImpl(sl()),
    );
  }
  sl.registerLazySingleton(() => GetProjectUpdates(sl()));
  sl.registerLazySingleton(() => RequestAssetAccess(sl()));

  sl.registerLazySingleton(() => FinanceLocalDatasource(sl()));
  if (!remoteEnabled) {
    sl.registerLazySingleton<FinanceRepository>(
      () => FinanceRepositoryImpl(sl()),
    );
  }
  sl.registerLazySingleton(() => GetProjectFinance(sl()));

  sl.registerLazySingleton(() {
    final datasource = AssetAccessLocalDatasource(db: sl(), clock: sl());
    sl<SessionTeardown>().register(datasource);
    return datasource;
  });
  if (!remoteEnabled) {
    sl.registerLazySingleton<AssetAccessRepository>(
      () => AssetAccessRepositoryImpl(sl()),
    );
  }

  sl.registerLazySingleton(
    () => DocumentsLocalDatasource(db: sl(), assetAccess: sl()),
  );
  if (!remoteEnabled) {
    sl.registerLazySingleton<DocumentRepository>(
      () => DocumentRepositoryImpl(sl()),
    );
  }
  sl.registerLazySingleton(() => GetProjectDocuments(sl()));
  sl.registerLazySingleton(() => RequestDocumentAccess(sl()));

  sl.registerLazySingleton(
    () => DesignsLocalDatasource(db: sl(), assetAccess: sl()),
  );
  if (!remoteEnabled) {
    sl.registerLazySingleton<DesignRepository>(() => DesignRepositoryImpl(sl()));
  }
  sl.registerLazySingleton(() => GetApprovedDesigns(sl()));
  sl.registerLazySingleton(() => RequestDesignAccess(sl()));

  sl.registerLazySingleton(() => SupportLocalDatasource(db: sl(), clock: sl()));
  if (!remoteEnabled) {
    sl.registerLazySingleton<SupportRepository>(
      () => SupportRepositoryImpl(sl()),
    );
  }
  sl.registerLazySingleton(() => GetSupportQueries(sl()));
  sl.registerLazySingleton(() => GetSupportQuery(sl()));
  sl.registerLazySingleton(() => GetSupportContexts(sl()));
  sl.registerLazySingleton(() => CreateSupportQuery(sl()));
  sl.registerLazySingleton(() => UpdateSupportStatus(sl()));

  final platformName = kIsWeb
      ? 'web'
      : (Platform.isIOS ? 'ios' : 'android');
  var installationId = 'install_local_demo';
  if (remoteEnabled) {
    const storage = FlutterSecureStorage();
    const key = 'rak_installation_id';
    final existing = await storage.read(key: key);
    if (existing != null && existing.isNotEmpty) {
      installationId = existing;
    } else {
      installationId = const Uuid().v4();
      await storage.write(key: key, value: installationId);
    }
  }
  sl.registerLazySingleton<DeviceIdentity>(
    () => DeviceIdentity(
      platform: remoteEnabled ? platformName : 'local',
      installationId: installationId,
      pushPermissionGranted: false,
    ),
  );
  sl.registerLazySingleton(() => NotificationsLocalDatasource(sl()));
  if (!remoteEnabled) {
    sl.registerLazySingleton<NotificationRepository>(
      () => NotificationRepositoryImpl(sl()),
    );
  }
  sl.registerLazySingleton(() => GetNotifications(sl()));
  sl.registerLazySingleton(() => MarkNotificationRead(sl()));
  sl.registerLazySingleton(() => RecheckNotificationAccess(sl()));
  sl.registerLazySingleton(
    () => RegisterDevice(
      sl(),
      sl(),
      resolveIdentity: !remoteEnabled
          ? null
          : () async {
              final base = sl<DeviceIdentity>();
              var granted = base.pushPermissionGranted;
              try {
                final status = await Permission.notification.request();
                granted = status.isGranted || status.isProvisional;
              } catch (_) {}
              String? pushToken = base.pushToken;
              try {
                final fcmToken = await FirebaseMessaging.instance.getToken();
                if (fcmToken != null && fcmToken.isNotEmpty) {
                  pushToken = fcmToken;
                }
              } catch (_) {}
              return DeviceIdentity(
                platform: base.platform,
                installationId: base.installationId,
                pushToken: pushToken,
                pushPermissionGranted: granted,
              );
            },
    ),
  );
  sl.registerLazySingleton(() => UnregisterDevice(sl(), sl()));

  sl.registerLazySingleton(
    () {
      final cubit = SessionCubit(
        getCurrentSession: sl(),
        logout: sl(),
        teardown: sl<SessionTeardown>(),
        onSessionEstablished: (accountId) async {
          await Future.wait([
            sl<RegisterDevice>()(accountId),
            sl<FavouritesCubit>().load(),
          ]);
        },
        onSessionCleared: (accountId) async {
          await sl<UnregisterDevice>()(accountId);
        },
      );
      if (remoteEnabled) {
        sl<ApiClient>().setOnUnauthorized(() => cubit.signOut());
      }
      return cubit;
    },
    dispose: (cubit) => cubit.close(),
  );
}
