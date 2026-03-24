import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/services/firebase_service.dart';

const String _warehouseId = 'WH_001';
const int _batchMaxWrites = 400;

class _SeedUser {
  _SeedUser({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    required this.createdAt,
  });

  final String uid;
  final String name;
  final String email;
  final String role;
  final DateTime createdAt;
}

class _SeedProduct {
  _SeedProduct({
    required this.id,
    required this.name,
    required this.categoryId,
    required this.qrCode,
    required this.price,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String categoryId;
  final String qrCode;
  final int price;
  final DateTime createdAt;
}

class _OrderRef {
  _OrderRef({
    required this.id,
    required this.type,
    required this.createdBy,
    required this.createdAt,
  });

  final String id;
  final String type; // IMPORT | EXPORT
  final String createdBy;
  final DateTime createdAt;
}

class _OrderItemData {
  _OrderItemData({
    required this.itemId,
    required this.orderType,
    required this.orderId,
    required this.productId,
    required this.quantity,
    required this.createdBy,
    required this.createdAt,
  });

  final String itemId;
  final String orderType; // IMPORT | EXPORT
  final String orderId;
  final String productId;
  final int quantity;
  final String createdBy;
  final DateTime createdAt;
}

class _TxAuditData {
  _TxAuditData({
    required this.transactionId,
    required this.orderId,
    required this.orderType,
    required this.userId,
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.createdAt,
  });

  final String transactionId;
  final String orderId;
  final String orderType; // IMPORT | EXPORT
  final String userId;
  final String productId;
  final String productName;
  final int quantity;
  final DateTime createdAt;
}

class _SetOp {
  _SetOp(this.ref, this.data);

  final DocumentReference<Map<String, dynamic>> ref;
  final Map<String, dynamic> data;
}

class _UpdateOp {
  _UpdateOp(this.ref, this.data);

  final DocumentReference<Map<String, dynamic>> ref;
  final Map<String, dynamic> data;
}

/// Seed toàn bộ dữ liệu cho hệ thống quản lý kho.
///
/// Collections:
/// - roles
/// - users
/// - categories
/// - products
/// - inventory
/// - import_orders
/// - export_orders
/// - order_items
/// - transactions
/// - audit_logs
Future<void> seedAllData() async {
  final db = FirebaseService.firestore;
  final random = Random();
  final now = DateTime.now();

  // Prevent duplicate seed.
  final existingProducts = await db.collection('products').limit(1).get();
  if (existingProducts.docs.isNotEmpty) {
    // ignore: avoid_print
    print('[SEED FULL] Skip: products đã tồn tại, không seed trùng.');
    return;
  }

  // ignore: avoid_print
  print('Seeding started...');

  // 1) ROLES
  // ignore: avoid_print
  print('Seeding roles...');
  await _seedRoles(db: db);

  // 2) USERS
  // ignore: avoid_print
  print('Seeding users...');
  final users = await _seedUsers(db: db, now: now);

  // 3) CATEGORIES
  // ignore: avoid_print
  print('Seeding categories...');
  final categoryIds = await _seedCategories(db: db, now: now);

  // 4) PRODUCTS
  // ignore: avoid_print
  print('Seeding products...');
  final products = await _seedProducts(
    db: db,
    now: now,
    random: random,
    categoryIds: categoryIds,
  );

  // 5) INVENTORY
  // ignore: avoid_print
  print('Seeding inventory...');
  await _seedInventory(db: db, now: now, products: products);

  // 6) IMPORT ORDERS
  // ignore: avoid_print
  print('Seeding import_orders...');
  final importOrders = await _seedImportOrders(
    db: db,
    now: now,
    random: random,
    users: users,
  );

  // 7) EXPORT ORDERS
  // ignore: avoid_print
  print('Seeding export_orders...');
  final exportOrders = await _seedExportOrders(
    db: db,
    now: now,
    random: random,
    users: users,
  );

  // 8) ORDER ITEMS
  // ignore: avoid_print
  print('Seeding order_items...');
  final orderItems = await _seedOrderItems(
    db: db,
    random: random,
    products: products,
    importOrders: importOrders,
    exportOrders: exportOrders,
  );

  // 9) TRANSACTIONS + update stock
  // ignore: avoid_print
  print('Seeding transactions...');
  final txResult = await _seedTransactions(
    db: db,
    orderItems: orderItems,
    products: products,
  );

  // 10) AUDIT LOGS
  // ignore: avoid_print
  print('Seeding audit_logs...');
  await _seedAuditLogs(
    db: db,
    users: users,
    orderItems: orderItems,
    txAudits: txResult.$4,
  );

  // ignore: avoid_print
  print('Seeding completed');
}

Future<void> _seedRoles({
  required FirebaseFirestore db,
}) async {
  final roles = <Map<String, String>>[
    {
      'role_id': 'ADMIN',
      'role_name': 'ADMIN',
      'description': 'System administrator with full access',
    },
    {
      'role_id': 'MANAGER',
      'role_name': 'MANAGER',
      'description': 'Warehouse manager with reporting privileges',
    },
    {
      'role_id': 'STAFF',
      'role_name': 'STAFF',
      'description': 'Warehouse staff for scan and inventory operations',
    },
  ];

  final ops = <_SetOp>[];
  for (final role in roles) {
    final roleId = role['role_id']!;
    final ref = db.collection('roles').doc(roleId);
    ops.add(_SetOp(ref, role));
  }
  await _commitSets(db, ops);
}

Future<List<_SeedUser>> _seedUsers({
  required FirebaseFirestore db,
  required DateTime now,
}) async {
  final users = <_SeedUser>[
    _SeedUser(
      uid: 'USR_ADMIN_001',
      name: 'Nguyen Admin',
      email: 'admin@test.com',
      role: 'ADMIN',
      createdAt: now.subtract(const Duration(days: 180)),
    ),
    _SeedUser(
      uid: 'USR_MANAGER_001',
      name: 'Tran Manager A',
      email: 'manager1@test.com',
      role: 'MANAGER',
      createdAt: now.subtract(const Duration(days: 150)),
    ),
    _SeedUser(
      uid: 'USR_MANAGER_002',
      name: 'Le Manager B',
      email: 'manager2@test.com',
      role: 'MANAGER',
      createdAt: now.subtract(const Duration(days: 140)),
    ),
    _SeedUser(
      uid: 'USR_STAFF_001',
      name: 'Pham Staff A',
      email: 'staff1@test.com',
      role: 'STAFF',
      createdAt: now.subtract(const Duration(days: 120)),
    ),
    _SeedUser(
      uid: 'USR_STAFF_002',
      name: 'Hoang Staff B',
      email: 'staff2@test.com',
      role: 'STAFF',
      createdAt: now.subtract(const Duration(days: 110)),
    ),
    _SeedUser(
      uid: 'USR_STAFF_003',
      name: 'Vu Staff C',
      email: 'staff3@test.com',
      role: 'STAFF',
      createdAt: now.subtract(const Duration(days: 100)),
    ),
  ];

  final ops = <_SetOp>[];
  for (final u in users) {
    final ref = db.collection('users').doc(u.uid);
    ops.add(
      _SetOp(ref, {
        'uid': u.uid,
        'name': u.name,
        'email': u.email,
        'role': u.role,
        'createdAt': Timestamp.fromDate(u.createdAt),
      }),
    );
  }

  await _commitSets(db, ops);
  return users;
}

Future<List<String>> _seedCategories({
  required FirebaseFirestore db,
  required DateTime now,
}) async {
  final categories = <Map<String, String>>[
    {'id': 'CAT_001', 'name': 'Electronics'},
    {'id': 'CAT_002', 'name': 'Accessories'},
    {'id': 'CAT_003', 'name': 'Office Supplies'},
    {'id': 'CAT_004', 'name': 'Furniture'},
    {'id': 'CAT_005', 'name': 'Storage'},
  ];

  final ops = <_SetOp>[];
  for (final c in categories) {
    final id = c['id']!;
    ops.add(
      _SetOp(
        db.collection('categories').doc(id),
        {
          'id': id,
          'name': c['name'],
          'createdAt': Timestamp.fromDate(now),
        },
      ),
    );
  }

  await _commitSets(db, ops);
  return categories.map((e) => e['id']!).toList();
}

Future<List<_SeedProduct>> _seedProducts({
  required FirebaseFirestore db,
  required DateTime now,
  required Random random,
  required List<String> categoryIds,
}) async {
  final names = <String>[
    'Laptop Dell Inspiron 15',
    'Laptop MacBook Pro 14',
    'Laptop HP ProBook',
    'Wireless Mouse Logitech M331',
    'Gaming Mouse Razer',
    'Mechanical Keyboard Keychron K2',
    'Office Keyboard Logitech K120',
    'Monitor Samsung 24"',
    'Monitor LG 27" 2K',
    'USB-C Hub 6 in 1',
    'External SSD 1TB',
    'External HDD 2TB',
    'Office Chair Ergonomic',
    'Standing Desk 120cm',
    'Laser Printer HP 107w',
    'Ink Printer Canon G3010',
    'A4 Paper Box 5000 Sheets',
    'Sticky Notes Pack',
    'WiFi Router AX1800',
    'Network Switch 24 Ports',
    'Barcode Scanner 2D',
    'QR Label Printer',
    'Warehouse Shelf 4 Tiers',
    'Plastic Storage Bin 60L',
    'Document Cabinet Steel',
  ];

  final products = <_SeedProduct>[];
  final ops = <_SetOp>[];

  for (var i = 0; i < names.length; i++) {
    final idx = i + 1;
    final id = 'PRD_${idx.toString().padLeft(3, '0')}';
    final qr = 'QR_${idx.toString().padLeft(3, '0')}';
    final categoryId = categoryIds[random.nextInt(categoryIds.length)];
    final price = 50000 + random.nextInt(30000000);

    final p = _SeedProduct(
      id: id,
      name: names[i],
      categoryId: categoryId,
      qrCode: qr,
      price: price,
      createdAt: now.subtract(Duration(days: random.nextInt(180))),
    );
    products.add(p);

    ops.add(
      _SetOp(
        db.collection('products').doc(id),
        {
          'id': p.id,
          'name': p.name,
          'categoryId': p.categoryId,
          'qrCode': p.qrCode,
          'price': p.price,
          'stock': 0,
          'createdAt': Timestamp.fromDate(p.createdAt),
        },
      ),
    );
  }

  await _commitSets(db, ops);
  return products;
}

Future<void> _seedInventory({
  required FirebaseFirestore db,
  required DateTime now,
  required List<_SeedProduct> products,
}) async {
  final ops = <_SetOp>[];
  for (final p in products) {
    final docId = '${p.id}_$_warehouseId';
    ops.add(
      _SetOp(
        db.collection('inventory').doc(docId),
        {
          'productId': p.id,
          'warehouseId': _warehouseId,
          'quantity': 0,
          'updatedAt': Timestamp.fromDate(now),
        },
      ),
    );
  }
  await _commitSets(db, ops);
}

Future<List<_OrderRef>> _seedImportOrders({
  required FirebaseFirestore db,
  required DateTime now,
  required Random random,
  required List<_SeedUser> users,
}) async {
  final suppliers = <String>[
    'Global Tech Supplies',
    'Viet Distribution Co.',
    'Saigon Office Goods',
    'Northern Hardware Ltd.',
    'Warehouse Partner JSC',
  ];
  final createdByPool = users.where((u) => u.role != 'STAFF').toList();

  final orders = <_OrderRef>[];
  final ops = <_SetOp>[];
  final months = _lastSixMonths(now);
  for (var i = 0; i < 20; i++) {
    final id = 'IMP_${(i + 1).toString().padLeft(3, '0')}';
    final by = createdByPool[random.nextInt(createdByPool.length)];
    final createdAt = _randomDateInMonth(months[i % months.length], random);
    orders.add(
      _OrderRef(
        id: id,
        type: 'IMPORT',
        createdBy: by.uid,
        createdAt: createdAt,
      ),
    );
    ops.add(
      _SetOp(
        db.collection('import_orders').doc(id),
        {
          'import_id': id,
          'supplier': suppliers[random.nextInt(suppliers.length)],
          'created_by': by.uid,
          'created_at': Timestamp.fromDate(createdAt),
          'status': 'completed',
        },
      ),
    );
  }

  await _commitSets(db, ops);
  return orders;
}

Future<List<_OrderRef>> _seedExportOrders({
  required FirebaseFirestore db,
  required DateTime now,
  required Random random,
  required List<_SeedUser> users,
}) async {
  final destinations = <String>[
    'Store Hanoi',
    'Store HCMC',
    'Store Da Nang',
    'Corporate Customer A',
    'Corporate Customer B',
  ];
  final createdByPool = users.where((u) => u.role != 'STAFF').toList();

  final orders = <_OrderRef>[];
  final ops = <_SetOp>[];
  final months = _lastSixMonths(now);
  for (var i = 0; i < 15; i++) {
    final id = 'EXP_${(i + 1).toString().padLeft(3, '0')}';
    final by = createdByPool[random.nextInt(createdByPool.length)];
    final createdAt = _randomDateInMonth(months[i % months.length], random);
    orders.add(
      _OrderRef(
        id: id,
        type: 'EXPORT',
        createdBy: by.uid,
        createdAt: createdAt,
      ),
    );
    ops.add(
      _SetOp(
        db.collection('export_orders').doc(id),
        {
          'export_id': id,
          'destination': destinations[random.nextInt(destinations.length)],
          'created_by': by.uid,
          'created_at': Timestamp.fromDate(createdAt),
          'status': 'completed',
        },
      ),
    );
  }

  await _commitSets(db, ops);
  return orders;
}

Future<List<_OrderItemData>> _seedOrderItems({
  required FirebaseFirestore db,
  required Random random,
  required List<_SeedProduct> products,
  required List<_OrderRef> importOrders,
  required List<_OrderRef> exportOrders,
}) async {
  final allOrders = <_OrderRef>[...importOrders, ...exportOrders]
    ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  final ops = <_SetOp>[];
  final result = <_OrderItemData>[];
  var counter = 0;

  // Dự báo tồn kho trong lúc tạo order_items để tránh export vượt tồn.
  final virtualStock = <String, int>{for (final p in products) p.id: 0};
  final topImportProduct = products.length > 1 ? products[1] : products.first;
  final topExportProducts = products.take(min(5, products.length)).toList();

  for (final order in allOrders) {
    final itemCount = 2 + random.nextInt(4); // 2..5
    final used = <String>{};

    // Candidate cho từng loại order.
    List<_SeedProduct> candidates;
    if (order.type == 'IMPORT') {
      candidates = products;
    } else {
      candidates = products.where((p) => (virtualStock[p.id] ?? 0) > 0).toList();
      if (candidates.length < 2) {
        // Nếu tồn ảo chưa đủ, fallback chọn toàn bộ products
        // (qty sẽ được clamp theo tồn ở dưới).
        candidates = products;
      }
    }

    // Ưu tiên top product để analytics nổi bật.
    final prioritized = <_SeedProduct>[];
    if (order.type == 'IMPORT') {
      prioritized.add(topImportProduct);
    } else {
      prioritized.addAll(topExportProducts);
    }

    _SeedProduct pickProduct() {
      // 60% chance pick from prioritized set nếu còn hợp lệ.
      final canPrioritize = prioritized.where((p) => !used.contains(p.id)).toList();
      if (canPrioritize.isNotEmpty && random.nextDouble() < 0.6) {
        return canPrioritize[random.nextInt(canPrioritize.length)];
      }
      final available = candidates.where((p) => !used.contains(p.id)).toList();
      if (available.isNotEmpty) {
        return available[random.nextInt(available.length)];
      }
      // fallback (trường hợp quá ít options)
      return products[random.nextInt(products.length)];
    }

    for (var i = 0; i < itemCount; i++) {
      final p = pickProduct();
      used.add(p.id);

      var qty = randomQuantity(random, min: 1, max: 20);
      if (order.type == 'IMPORT' && p.id == topImportProduct.id) {
        qty = randomQuantity(random, min: 10, max: 20);
      }
      if (order.type == 'EXPORT' &&
          topExportProducts.any((tp) => tp.id == p.id)) {
        qty = randomQuantity(random, min: 6, max: 20);
      }

      if (order.type == 'EXPORT') {
        final current = virtualStock[p.id] ?? 0;
        if (current <= 0) {
          continue;
        }
        if (qty > current) qty = current;
        if (qty <= 0) continue;
      }

      if (order.type == 'IMPORT') {
        virtualStock[p.id] = (virtualStock[p.id] ?? 0) + qty;
      } else {
        virtualStock[p.id] = (virtualStock[p.id] ?? 0) - qty;
      }

      counter++;
      final itemId = 'ITEM_${counter.toString().padLeft(4, '0')}';
      final item = _OrderItemData(
        itemId: itemId,
        orderType: order.type,
        orderId: order.id,
        productId: p.id,
        quantity: qty,
        createdBy: order.createdBy,
        createdAt: order.createdAt,
      );
      result.add(item);
      ops.add(
        _SetOp(
          db.collection('order_items').doc(itemId),
          {
            'item_id': item.itemId,
            'order_type': item.orderType,
            'order_id': item.orderId,
            'product_id': item.productId,
            'quantity': item.quantity,
          },
        ),
      );
    }
  }

  await _commitSets(db, ops);
  return result;
}

/// Returns:
/// - stockMap
/// - inventoryMap
/// - transactions count
/// - transaction audit data
Future<(Map<String, int>, Map<String, int>, int, List<_TxAuditData>)> _seedTransactions({
  required FirebaseFirestore db,
  required List<_OrderItemData> orderItems,
  required List<_SeedProduct> products,
}) async {
  final stockMap = <String, int>{for (final p in products) p.id: 0};
  final inventoryMap = <String, int>{for (final p in products) p.id: 0};
  final txOps = <_SetOp>[];
  final txAudits = <_TxAuditData>[];
  final productsById = <String, _SeedProduct>{for (final p in products) p.id: p};

  var txCounter = 0;

  bool addTx({
    required _OrderItemData item,
  }) {
    final product = productsById[item.productId];
    if (product == null) return false;
    final isImport = item.orderType == 'IMPORT';
    final qty = item.quantity;
    final current = stockMap[product.id] ?? 0;
    final next = isImport ? current + qty : current - qty;
    if (next < 0) return false;

    stockMap[product.id] = next;
    inventoryMap[product.id] = next;
    txCounter++;
    final id = 'TX_${txCounter.toString().padLeft(4, '0')}';
    txOps.add(
      _SetOp(
        db.collection('transactions').doc(id),
        {
          'id': id,
          'productId': product.id,
          'productName': product.name,
          'quantity': qty,
          'type': isImport ? 'IMPORT' : 'EXPORT',
          'createdAt': Timestamp.fromDate(item.createdAt),
          'createdBy': item.createdBy,
        },
      ),
    );
    txAudits.add(
      _TxAuditData(
        transactionId: id,
        orderId: item.orderId,
        orderType: item.orderType,
        userId: item.createdBy,
        productId: product.id,
        productName: product.name,
        quantity: qty,
        createdAt: item.createdAt,
      ),
    );
    return true;
  }

  // Generate transactions FROM order_items only.
  // Sort theo thời gian để stock progression nhất quán.
  final sortedItems = [...orderItems]
    ..sort((a, b) {
      final c = a.createdAt.compareTo(b.createdAt);
      if (c != 0) return c;
      // IMPORT trước EXPORT khi cùng thời điểm để tránh âm stock giả.
      if (a.orderType == b.orderType) return 0;
      return a.orderType == 'IMPORT' ? -1 : 1;
    });

  for (final item in sortedItems) {
    addTx(item: item);
  }

  await _commitSets(db, txOps);

  // Update BOTH products.stock and inventory.quantity
  final updateOps = <_UpdateOp>[];
  for (final p in products) {
    final stock = stockMap[p.id] ?? 0;
    updateOps.add(
      _UpdateOp(
        db.collection('products').doc(p.id),
        {'stock': stock},
      ),
    );
    final invDocId = '${p.id}_$_warehouseId';
    updateOps.add(
      _UpdateOp(
        db.collection('inventory').doc(invDocId),
        {
          'quantity': stock,
          'updatedAt': Timestamp.now(),
        },
      ),
    );
  }
  await _commitUpdates(db, updateOps);

  return (stockMap, inventoryMap, txCounter, txAudits);
}

Future<void> _seedAuditLogs({
  required FirebaseFirestore db,
  required List<_SeedUser> users,
  required List<_OrderItemData> orderItems,
  required List<_TxAuditData> txAudits,
}) async {
  final ops = <_SetOp>[];
  var index = 0;
  final usersById = {for (final u in users) u.uid: u};

  // login logs
  for (final u in users) {
    index++;
    final id = 'LOG_${index.toString().padLeft(4, '0')}';
    ops.add(
      _SetOp(
        db.collection('audit_logs').doc(id),
        {
          'log_id': id,
          'user_id': u.uid,
          'action': 'User ${u.name} logged in',
          'timestamp': Timestamp.fromDate(u.createdAt),
        },
      ),
    );
  }

  // Order-level logs (link logs to orders)
  final orderSeen = <String, _OrderItemData>{};
  for (final item in orderItems) {
    orderSeen.putIfAbsent(item.orderId, () => item);
  }
  final sortedOrders = orderSeen.values.toList()
    ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  for (final order in sortedOrders) {
    index++;
    final id = 'LOG_${index.toString().padLeft(4, '0')}';
    final user = usersById[order.createdBy];
    final actor = user?.name ?? order.createdBy;
    ops.add(
      _SetOp(
        db.collection('audit_logs').doc(id),
        {
          'log_id': id,
          'user_id': order.createdBy,
          'action': order.orderType == 'IMPORT'
              ? 'User $actor created import order ${order.orderId}'
              : 'User $actor created export order ${order.orderId}',
          'timestamp': Timestamp.fromDate(order.createdAt),
          'order_id': order.orderId,
          'order_type': order.orderType,
        },
      ),
    );
  }

  // Transaction logs with real action text and links.
  final sortedTx = [...txAudits]..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  for (final tx in sortedTx) {
    index++;
    final id = 'LOG_${index.toString().padLeft(4, '0')}';
    final user = usersById[tx.userId];
    final actor = user?.name ?? tx.userId;
    final action = tx.orderType == 'IMPORT'
        ? 'User $actor imported ${tx.quantity} ${tx.productName}'
        : 'User $actor exported ${tx.quantity} ${tx.productName}';
    ops.add(
      _SetOp(
        db.collection('audit_logs').doc(id),
        {
          'log_id': id,
          'user_id': tx.userId,
          'action': action,
          'timestamp': Timestamp.fromDate(tx.createdAt),
          'transaction_id': tx.transactionId,
          'order_id': tx.orderId,
          'order_type': tx.orderType,
          'product_id': tx.productId,
          'quantity': tx.quantity,
        },
      ),
    );
  }

  await _commitSets(db, ops);
}

String randomName(Random random) {
  const names = <String>[
    'An',
    'Binh',
    'Cuong',
    'Dung',
    'Giang',
    'Huy',
    'Khanh',
    'Linh',
    'Minh',
    'Nam',
    'Phuong',
    'Quang',
    'Son',
    'Trang',
    'Vy',
  ];
  return names[random.nextInt(names.length)];
}

int randomQuantity(Random random, {int min = 1, int max = 20}) {
  return min + random.nextInt(max - min + 1);
}

DateTime randomDate(Random random, DateTime now) {
  return _randomDateInLast6Months(now, random);
}

DateTime _randomDateInLast6Months(DateTime now, Random random) {
  const maxDays = 180;
  const maxMinutes = 24 * 60;
  final daysAgo = random.nextInt(maxDays + 1);
  final minutes = random.nextInt(maxMinutes);
  final base = now.subtract(Duration(days: daysAgo));
  return DateTime(base.year, base.month, base.day).add(Duration(minutes: minutes));
}

List<DateTime> _lastSixMonths(DateTime now) {
  final current = DateTime(now.year, now.month, 1);
  final months = <DateTime>[];
  for (var i = 5; i >= 0; i--) {
    months.add(DateTime(current.year, current.month - i, 1));
  }
  return months;
}

DateTime _randomDateInMonth(DateTime monthStart, Random random) {
  final next = DateTime(monthStart.year, monthStart.month + 1, 1);
  final days = next.difference(monthStart).inDays;
  final dayOffset = random.nextInt(days);
  final minuteOffset = random.nextInt(24 * 60);
  return monthStart.add(Duration(days: dayOffset, minutes: minuteOffset));
}

Future<void> _commitSets(FirebaseFirestore db, List<_SetOp> ops) async {
  if (ops.isEmpty) return;
  var i = 0;
  while (i < ops.length) {
    final batch = db.batch();
    final end = min(i + _batchMaxWrites, ops.length);
    for (var j = i; j < end; j++) {
      batch.set(ops[j].ref, ops[j].data, SetOptions(merge: true));
    }
    await batch.commit();
    i = end;
  }
}

Future<void> _commitUpdates(FirebaseFirestore db, List<_UpdateOp> ops) async {
  if (ops.isEmpty) return;
  var i = 0;
  while (i < ops.length) {
    final batch = db.batch();
    final end = min(i + _batchMaxWrites, ops.length);
    for (var j = i; j < end; j++) {
      batch.update(ops[j].ref, ops[j].data);
    }
    await batch.commit();
    i = end;
  }
}

