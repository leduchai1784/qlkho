enum TransactionType {
  import,
  export,
}

extension TransactionTypeFirestore on TransactionType {
  /// Chuẩn lưu Firestore: "IMPORT" | "EXPORT"
  String toFirestore() {
    return switch (this) {
      TransactionType.import => 'IMPORT',
      TransactionType.export => 'EXPORT',
    };
  }
}

extension TransactionTypeFromFirestore on String {
  /// Parse từ Firestore về enum.
  /// Hỗ trợ thêm các giá trị legacy để app không bị trống dữ liệu khi
  /// tồn tại transaction cũ (import/export, IN/OUT).
  TransactionType fromFirestore() {
    final v = trim().toUpperCase();
    return switch (v) {
      'IMPORT' || 'IMPORTS' || 'IMPORT_KHO' || 'IN' => TransactionType.import,
      'EXPORT' || 'EXPORTS' || 'OUT' => TransactionType.export,
      _ => throw ArgumentError('Unknown TransactionType: "$this"'),
    };
  }
}

