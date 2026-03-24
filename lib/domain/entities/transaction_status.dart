enum TransactionStatus { pending, approved, rejected }

extension TransactionStatusFirestore on TransactionStatus {
  String toFirestore() {
    return switch (this) {
      TransactionStatus.pending => 'PENDING',
      TransactionStatus.approved => 'APPROVED',
      TransactionStatus.rejected => 'REJECTED',
    };
  }
}

extension TransactionStatusFromFirestore on String {
  TransactionStatus toTransactionStatus() {
    final v = trim().toUpperCase();
    return switch (v) {
      'APPROVED' => TransactionStatus.approved,
      'REJECTED' => TransactionStatus.rejected,
      _ => TransactionStatus.pending,
    };
  }
}
