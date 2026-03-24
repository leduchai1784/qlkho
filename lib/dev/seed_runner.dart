import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../core/constants/firestore_paths.dart';
import '../core/services/firebase_service.dart';
import 'seed_data.dart';
import 'seed_full_data.dart';

/// Chạy seed đầy đủ cho môi trường local/dev.
///
/// Safety:
/// - Chỉ cho phép chạy ở debug mode.
/// - Bắt buộc truyền [confirmed] = true để tránh chạy nhầm.
/// - Chặn seed trùng khi products đã có dữ liệu (trừ khi [allowIfSeeded] = true).
Future<void> runSeed({
  required bool confirmed,
  bool allowIfSeeded = false,
}) async {
  if (!kDebugMode) {
    throw StateError('runSeed() chỉ được phép chạy ở debug mode.');
  }

  if (!confirmed) {
    throw StateError(
      'Seed chưa được xác nhận. Hãy gọi runSeed(confirmed: true).',
    );
  }

  final db = FirebaseService.firestore;
  final productsSnap = await db
      .collection(FirestorePaths.products)
      .limit(1)
      .get();

  if (productsSnap.docs.isNotEmpty && !allowIfSeeded) {
    // ignore: avoid_print
    print(
      '[SEED] Skip: products đã có dữ liệu. '
      'Dùng allowIfSeeded: true nếu muốn seed chồng.',
    );
    return;
  }

  // ignore: avoid_print
  print('Seeding started...');
  await seedBasicData();
  await seedTransactions();
  // ignore: avoid_print
  print('Seeding completed');
}

/// Reset dữ liệu DB cho môi trường dev/local.
///
/// - Xóa `products`, `transactions`
/// - `users` là optional qua [includeUsers]
/// - Dùng batch delete theo từng đợt để an toàn
///
/// Safety:
/// - Chỉ cho phép chạy ở debug mode.
/// - Bắt buộc truyền [force] = true để tránh xóa nhầm.
Future<void> resetDatabase({
  bool force = false,
  bool includeUsers = false,
}) async {
  if (!kDebugMode) {
    throw StateError('resetDatabase() chỉ được phép chạy ở debug mode.');
  }

  if (!force) {
    throw StateError(
      'Chưa xác nhận xóa dữ liệu. Hãy gọi resetDatabase(force: true).',
    );
  }

  final db = FirebaseService.firestore;
  // ignore: avoid_print
  print('[RESET] Reset database started...');

  final collections = <String>[
    FirestorePaths.products,
    FirestorePaths.transactions,
    if (includeUsers) FirestorePaths.users,
  ];

  for (final collection in collections) {
    final deleted = await _deleteCollectionInBatches(
      db: db,
      collectionPath: collection,
    );
    // ignore: avoid_print
    print('[RESET] deleted $deleted docs from "$collection"');
  }

  // ignore: avoid_print
  print('[RESET] Reset database completed.');
}

Future<int> _deleteCollectionInBatches({
  required FirebaseFirestore db,
  required String collectionPath,
  int pageSize = 400,
}) async {
  var totalDeleted = 0;

  while (true) {
    final snap = await db.collection(collectionPath).limit(pageSize).get();
    if (snap.docs.isEmpty) break;

    final batch = db.batch();
    for (final doc in snap.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
    totalDeleted += snap.docs.length;

    // Nếu ít hơn pageSize thì đã xóa hết.
    if (snap.docs.length < pageSize) break;
  }

  return totalDeleted;
}

/// Seed FULL dataset (reset DB -> seedAllData).
///
/// Chỉ chạy ở debug mode và luôn hỏi xác nhận trước khi xóa dữ liệu.
Future<void> runSeedFull() async {
  if (!kDebugMode) {
    throw StateError('runSeedFull() chỉ được phép chạy ở debug mode.');
  }

  final ok = await _confirmReset();
  if (!ok) {
    // ignore: avoid_print
    print('[SEED FULL] Cancelled by user.');
    return;
  }

  // Xóa cả users để tránh dữ liệu role/user cũ gây nhiễu.
  await resetDatabase(force: true, includeUsers: true);
  await seedAllData();
}

Future<bool> _confirmReset() async {
  // Nếu không có stdin (môi trường không console), mặc định huỷ để an toàn.
  if (stdin.hasTerminal == false) return false;

  // ignore: avoid_print
  print('[SEED FULL] WARNING: This will DELETE products, transactions, users.');
  // ignore: avoid_print
  print("[SEED FULL] Type 'YES' to confirm reset:");
  final input = stdin.readLineSync();
  return input != null && input.trim().toUpperCase() == 'YES';
}

