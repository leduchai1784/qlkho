import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/services/auth_role_notifier.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/analytics_service.dart';
import '../../core/services/admin_service.dart';
import '../../core/services/firestore_service.dart';
import '../../core/services/inventory_service.dart';
import '../../core/services/inventory_report_service.dart';
import '../../core/services/report_service.dart';
import '../../data/datasources/product_firestore_datasource.dart';
import '../../data/datasources/transaction_firestore_datasource.dart';
import '../../data/repositories/product_repository_impl.dart';
import '../../domain/repositories/product_repository.dart';

final authRoleNotifierProvider = Provider<AuthRoleNotifier>(
  (ref) => authRoleNotifier,
);

final authServiceProvider = Provider<AuthService>(
  (ref) => AuthService(ref.watch(firestoreServiceProvider)),
);
final firestoreServiceProvider = Provider<FirestoreService>(
  (ref) => const FirestoreService(),
);

final productFirestoreDataSourceProvider = Provider<ProductFirestoreDataSource>(
  (ref) => ProductFirestoreDataSource(ref.watch(firestoreServiceProvider)),
);

final transactionFirestoreDataSourceProvider =
    Provider<TransactionFirestoreDataSource>(
      (ref) =>
          TransactionFirestoreDataSource(ref.watch(firestoreServiceProvider)),
    );

final productRepositoryProvider = Provider<ProductRepository>(
  (ref) => ProductRepositoryImpl(ref.watch(productFirestoreDataSourceProvider)),
);

final analyticsServiceProvider = Provider<AnalyticsService>(
  (ref) => AnalyticsService(),
);

final reportServiceProvider = Provider<ReportService>((ref) => ReportService());

final inventoryServiceProvider = Provider<InventoryService>(
  (ref) => InventoryService(),
);

final inventoryReportServiceProvider = Provider<InventoryReportService>(
  (ref) => InventoryReportService(),
);

final adminServiceProvider = Provider<AdminService>((ref) => AdminService());
