import 'package:cloud_firestore/cloud_firestore.dart';

import '../constants/firestore_paths.dart';
import 'firebase_service.dart';

class FirestoreService {
  const FirestoreService();

  FirebaseFirestore get _db => FirebaseService.firestore;

  CollectionReference<Map<String, dynamic>> users() =>
      _db.collection(FirestorePaths.users);

  CollectionReference<Map<String, dynamic>> products() =>
      _db.collection(FirestorePaths.products);

  CollectionReference<Map<String, dynamic>> transactions() =>
      _db.collection(FirestorePaths.transactions);

  CollectionReference<Map<String, dynamic>> inventoryChecks() =>
      _db.collection(FirestorePaths.inventoryChecks);
}

