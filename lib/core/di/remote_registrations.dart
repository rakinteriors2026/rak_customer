import 'package:get_it/get_it.dart';
import 'package:rak_customer/core/data/repositories/asset_access_remote_repository_impl.dart';
import 'package:rak_customer/core/domain/repositories/asset_access_repository.dart';
import 'package:rak_customer/core/domain/repositories/auth_repository.dart';
import 'package:rak_customer/core/domain/repositories/shop_branch_repository.dart';
import 'package:rak_customer/core/network/api_client.dart';
import 'package:rak_customer/features/auth/data/repositories/auth_remote_repository_impl.dart';
import 'package:rak_customer/features/cart/data/repositories/cart_remote_repository_impl.dart';
import 'package:rak_customer/features/cart/data/repositories/checkout_remote_repository_impl.dart';
import 'package:rak_customer/features/cart/domain/repositories/cart_repository.dart';
import 'package:rak_customer/features/cart/domain/repositories/checkout_repository.dart';
import 'package:rak_customer/features/catalogue/data/repositories/catalogue_remote_repository_impl.dart';
import 'package:rak_customer/features/catalogue/data/repositories/enquiry_remote_repository_impl.dart';
import 'package:rak_customer/features/catalogue/data/repositories/shop_branch_remote_repository_impl.dart';
import 'package:rak_customer/features/catalogue/data/repositories/wishlist_remote_repository_impl.dart';
import 'package:rak_customer/features/catalogue/domain/repositories/catalogue_repository.dart';
import 'package:rak_customer/features/catalogue/domain/repositories/enquiry_repository.dart';
import 'package:rak_customer/features/catalogue/domain/repositories/wishlist_repository.dart';
import 'package:rak_customer/features/designs/data/repositories/design_remote_repository_impl.dart';
import 'package:rak_customer/features/designs/domain/repositories/design_repository.dart';
import 'package:rak_customer/features/documents/data/repositories/document_remote_repository_impl.dart';
import 'package:rak_customer/features/documents/domain/repositories/document_repository.dart';
import 'package:rak_customer/features/finance/data/repositories/finance_remote_repository_impl.dart';
import 'package:rak_customer/features/finance/domain/repositories/finance_repository.dart';
import 'package:rak_customer/features/notifications/data/repositories/notification_remote_repository_impl.dart';
import 'package:rak_customer/features/notifications/domain/repositories/notification_repository.dart';
import 'package:rak_customer/features/projects/data/repositories/project_remote_repository_impl.dart';
import 'package:rak_customer/features/projects/domain/repositories/project_repository.dart';
import 'package:rak_customer/features/services/data/repositories/service_remote_repository_impl.dart';
import 'package:rak_customer/features/services/domain/repositories/service_repository.dart';
import 'package:rak_customer/features/showcase/data/repositories/showcase_remote_repository_impl.dart';
import 'package:rak_customer/features/showcase/domain/repositories/showcase_repository.dart';
import 'package:rak_customer/features/support/data/repositories/support_remote_repository_impl.dart';
import 'package:rak_customer/features/support/domain/repositories/support_repository.dart';
import 'package:rak_customer/features/updates/data/repositories/updates_remote_repository_impl.dart';
import 'package:rak_customer/features/updates/domain/repositories/updates_repository.dart';

void registerRemoteRepositories(GetIt sl) {
  sl.registerLazySingleton<ApiClient>(
    () => ApiClient(sessionStorage: sl()),
  );
  sl.registerLazySingleton<AuthRepository>(
    () => AuthRemoteRepositoryImpl(
      api: sl(),
      sessionStorage: sl(),
      clock: sl(),
    ),
  );
  sl.registerLazySingleton<ProjectRepository>(
    () => ProjectRemoteRepositoryImpl(sl()),
  );
  sl.registerLazySingleton<CatalogueRepository>(
    () => CatalogueRemoteRepositoryImpl(sl()),
  );
  sl.registerLazySingleton<ShopBranchRepository>(
    () => ShopBranchRemoteRepositoryImpl(sl()),
    dispose: (repo) => (repo as ShopBranchRemoteRepositoryImpl).dispose(),
  );
  sl.registerLazySingleton<EnquiryRepository>(
    () => EnquiryRemoteRepositoryImpl(api: sl(), localFallback: sl()),
  );
  sl.registerLazySingleton<WishlistRepository>(
    () => WishlistRemoteRepositoryImpl(sl()),
  );
  sl.registerLazySingleton<ShowcaseRepository>(
    () => ShowcaseRemoteRepositoryImpl(sl()),
  );
  sl.registerLazySingleton<ServiceRepository>(
    () => ServiceRemoteRepositoryImpl(sl()),
  );
  sl.registerLazySingleton<CartRepository>(
    () => CartRemoteRepositoryImpl(sl()),
  );
  sl.registerLazySingleton<CheckoutRepository>(
    () => CheckoutRemoteRepositoryImpl(sl()),
  );
  sl.registerLazySingleton<AssetAccessRepository>(
    () => AssetAccessRemoteRepositoryImpl(sl()),
  );
  sl.registerLazySingleton<UpdatesRepository>(
    () => UpdatesRemoteRepositoryImpl(api: sl(), assetAccess: sl()),
  );
  sl.registerLazySingleton<FinanceRepository>(
    () => FinanceRemoteRepositoryImpl(sl()),
  );
  sl.registerLazySingleton<DocumentRepository>(
    () => DocumentRemoteRepositoryImpl(api: sl(), assetAccess: sl()),
  );
  sl.registerLazySingleton<DesignRepository>(
    () => DesignRemoteRepositoryImpl(api: sl(), assetAccess: sl()),
  );
  sl.registerLazySingleton<SupportRepository>(
    () => SupportRemoteRepositoryImpl(sl()),
  );
  sl.registerLazySingleton<NotificationRepository>(
    () => NotificationRemoteRepositoryImpl(sl()),
  );
}
