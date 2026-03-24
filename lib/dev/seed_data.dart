import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants/firestore_paths.dart';
import '../core/services/firebase_service.dart';

/// Seed dữ liệu cơ bản cho app quản lý kho.
///
/// Gồm:
/// - users (ADMIN / MANAGER / STAFF)
/// - products (>= 15 sản phẩm mẫu)
///
/// Lưu ý:
/// - Cần gọi sau khi Firebase đã được initialize.
/// - Dùng batch write để tăng hiệu năng.
Future<void> seedBasicData() async {
  final db = FirebaseService.firestore;
  final now = Timestamp.now();
  final random = Random();

  final users = <Map<String, dynamic>>[
    {
      'uid': 'seed_admin_001',
      'email': 'admin@test.com',
      'role': 'ADMIN',
      'createdAt': now,
    },
    {
      'uid': 'seed_manager_001',
      'email': 'manager@test.com',
      'role': 'MANAGER',
      'createdAt': now,
    },
    {
      'uid': 'seed_staff_001',
      'email': 'staff@test.com',
      'role': 'STAFF',
      'createdAt': now,
    },
  ];

  final productNames = <String>[
    'Laptop Dell Inspiron',
    'Laptop MacBook Air',
    'Wireless Mouse Logitech',
    'Mechanical Keyboard',
    '27-inch Monitor Samsung',
    'USB-C Hub 7-in-1',
    'External SSD 1TB',
    'Office Chair Ergonomic',
    'Laser Printer HP',
    'A4 Printing Paper Box',
    'Wi-Fi Router Dual Band',
    'Network Switch 24 Port',
    'HD Webcam 1080p',
    'Noise Cancelling Headset',
    'Barcode Scanner',
  ];

  final products = <Map<String, dynamic>>[];
  for (var i = 0; i < productNames.length; i++) {
    final index = i + 1;
    final productId = 'prod_${index.toString().padLeft(3, '0')}';
    final qrCode = 'QR_${index.toString().padLeft(3, '0')}';
    final price = 100000 + random.nextInt(20000000);
    final stock = 10 + random.nextInt(91); // 10..100

    products.add({
      'id': productId,
      'name': productNames[i],
      'qrCode': qrCode,
      'price': price,
      'stock': stock,
      'createdAt': now,
    });
  }

  final batch = db.batch();

  for (final user in users) {
    final uid = user['uid'] as String;
    final docRef = db.collection(FirestorePaths.users).doc(uid);
    batch.set(docRef, user, SetOptions(merge: true));
  }

  for (final product in products) {
    final id = product['id'] as String;
    final docRef = db.collection(FirestorePaths.products).doc(id);
    batch.set(docRef, product, SetOptions(merge: true));
  }

  await batch.commit();

  final usersSnap = await db.collection(FirestorePaths.users).get();
  final productsSnap = await db.collection(FirestorePaths.products).get();

  // ignore: avoid_print
  print('[SEED] Done seeding basic data');
  // ignore: avoid_print
  print('[SEED] total users: ${usersSnap.docs.length}');
  // ignore: avoid_print
  print('[SEED] total products: ${productsSnap.docs.length}');
}

/// Seed dữ liệu giao dịch thực tế cho 6 tháng gần nhất.
///
/// Yêu cầu:
/// - Dùng products hiện có
/// - Tạo khoảng 200-300 transactions
/// - IMPORT ~60%, EXPORT ~40%
/// - quantity 1..20
/// - createdAt ngẫu nhiên trong 6 tháng gần đây
/// - cập nhật stock sản phẩm tương ứng và không để âm
Future<void> seedTransactions() async {
  final db = FirebaseService.firestore;
  final random = Random();
  final now = DateTime.now();

  final productsSnap = await db.collection(FirestorePaths.products).get();
  if (productsSnap.docs.isEmpty) {
    // ignore: avoid_print
    print('[SEED] No products found. Run seedBasicData() first.');
    return;
  }

  final usersSnap = await db.collection(FirestorePaths.users).get();
  final userIds = usersSnap.docs.map((d) => d.id).toList();
  final seededCreatedBy = userIds.isNotEmpty ? userIds : <String>['seed_admin_001'];

  final products = productsSnap.docs
      .map(
        (d) => _SeedProductState(
          id: d.id,
          name: (d.data()['name'] ?? '').toString(),
          stock: (d.data()['stock'] as num?)?.toInt() ?? 0,
        ),
      )
      .toList();

  final totalTransactionsTarget = 220 + random.nextInt(61); // 220..280
  var successCount = 0;
  final byId = <String, _SeedProductState>{for (final p in products) p.id: p};

  // Pattern analytics:
  // - Product A: top export
  // - Product B: top import
  // - Ít nhất 5 top products có export volume cao
  final productA = products.first;
  final productB = products.length > 1 ? products[1] : products.first;
  final topExportProducts = products.take(min(5, products.length)).toList();

  final months = _lastSixMonths(now);

  Future<void> addTx({
    required _SeedProductState product,
    required bool isImport,
    required int quantity,
    required DateTime createdAt,
  }) async {
    var safeQty = quantity.clamp(1, 20);
    if (!isImport) {
      if (product.stock <= 0) {
        return;
      }
      if (safeQty > product.stock) {
        safeQty = product.stock;
      }
      if (safeQty <= 0) return;
    }
    final createdBy = seededCreatedBy[random.nextInt(seededCreatedBy.length)];
    final ok = await _applySeedTransaction(
      db: db,
      product: product,
      quantity: safeQty,
      isImport: isImport,
      createdAt: createdAt,
      createdBy: createdBy,
    );
    if (ok) successCount++;
  }

  // 1) Bảo đảm mỗi tháng đều có dữ liệu + pattern A/B + top export products
  for (final monthStart in months) {
    // Product B: high import
    for (var i = 0; i < 4; i++) {
      await addTx(
        product: productB,
        isImport: true,
        quantity: 12 + random.nextInt(9), // 12..20
        createdAt: _randomDateInMonth(monthStart, random),
      );
    }

    // Product A: high export
    for (var i = 0; i < 4; i++) {
      if (productA.stock < 8) {
        await addTx(
          product: productA,
          isImport: true,
          quantity: 10 + random.nextInt(11),
          createdAt: _randomDateInMonth(monthStart, random),
        );
      }
      await addTx(
        product: productA,
        isImport: false,
        quantity: 8 + random.nextInt(13), // 8..20
        createdAt: _randomDateInMonth(monthStart, random),
      );
    }

    // Ít nhất 5 sản phẩm có export volume cao
    for (final p in topExportProducts) {
      if (p.stock < 6) {
        await addTx(
          product: p,
          isImport: true,
          quantity: 10 + random.nextInt(11),
          createdAt: _randomDateInMonth(monthStart, random),
        );
      }
      await addTx(
        product: p,
        isImport: false,
        quantity: 6 + random.nextInt(11), // 6..16
        createdAt: _randomDateInMonth(monthStart, random),
      );
    }
  }

  // 2) Fill thêm random để đạt target 220..280, giữ tỷ lệ import/export ~60/40
  while (successCount < totalTransactionsTarget) {
    final p = byId.values.elementAt(random.nextInt(byId.length));
    var isImport = random.nextDouble() < 0.6;
    var qty = 1 + random.nextInt(20);

    if (!isImport) {
      if (p.stock <= 0) {
        isImport = true;
      } else if (qty > p.stock) {
        qty = p.stock;
      }
    }

    await addTx(
      product: p,
      isImport: isImport,
      quantity: qty,
      createdAt: _randomDateInLast6Months(now, random),
    );
  }

  final txCount = (await db.collection(FirestorePaths.transactions).get()).docs.length;
  final productCount = (await db.collection(FirestorePaths.products).get()).docs.length;

  // ignore: avoid_print
  print('[SEED] Done seeding transactions');
  // ignore: avoid_print
  print('[SEED] generated transactions: $successCount / $totalTransactionsTarget');
  // ignore: avoid_print
  print('[SEED] total transactions in DB: $txCount');
  // ignore: avoid_print
  print('[SEED] total products in DB: $productCount');
  // ignore: avoid_print
  print('[SEED] top export product(A): ${productA.name}');
  // ignore: avoid_print
  print('[SEED] top import product(B): ${productB.name}');
}

DateTime _randomDateInLast6Months(DateTime now, Random random) {
  const maxDays = 180;
  const maxMinutes = 24 * 60;
  final daysAgo = random.nextInt(maxDays + 1);
  final minutesOffset = random.nextInt(maxMinutes);
  final base = now.subtract(Duration(days: daysAgo));
  return DateTime(
    base.year,
    base.month,
    base.day,
    0,
    0,
    0,
  ).add(Duration(minutes: minutesOffset));
}

List<DateTime> _lastSixMonths(DateTime now) {
  final currentMonthStart = DateTime(now.year, now.month, 1);
  final months = <DateTime>[];
  for (var i = 5; i >= 0; i--) {
    final d = DateTime(currentMonthStart.year, currentMonthStart.month - i, 1);
    months.add(d);
  }
  return months;
}

DateTime _randomDateInMonth(DateTime monthStart, Random random) {
  final nextMonthStart = DateTime(monthStart.year, monthStart.month + 1, 1);
  final daysInMonth = nextMonthStart.difference(monthStart).inDays;
  final dayOffset = random.nextInt(daysInMonth);
  final minuteOffset = random.nextInt(24 * 60);
  return monthStart.add(Duration(days: dayOffset, minutes: minuteOffset));
}

Future<bool> _applySeedTransaction({
  required FirebaseFirestore db,
  required _SeedProductState product,
  required int quantity,
  required bool isImport,
  required DateTime createdAt,
  required String createdBy,
}) async {
  final txDocRef = db.collection(FirestorePaths.transactions).doc();
  final productRef = db.collection(FirestorePaths.products).doc(product.id);
  final delta = isImport ? quantity : -quantity;

  var committed = false;
  await db.runTransaction<void>((tx) async {
    final productSnap = await tx.get(productRef);
    final data = productSnap.data();
    if (data == null) return;

    final currentStock = (data['stock'] as num?)?.toInt() ?? 0;
    final nextStock = currentStock + delta;
    if (nextStock < 0) return;

    tx.update(productRef, {'stock': nextStock});
    tx.set(txDocRef, {
      'id': txDocRef.id,
      'productId': product.id,
      'productName': product.name,
      'quantity': quantity,
      'type': isImport ? 'IMPORT' : 'EXPORT',
      'createdAt': Timestamp.fromDate(createdAt),
      'createdBy': createdBy,
    });

    product.stock = nextStock;
    committed = true;
  });

  return committed;
}

class _SeedProductState {
  _SeedProductState({
    required this.id,
    required this.name,
    required this.stock,
  });

  final String id;
  final String name;
  int stock;
}

