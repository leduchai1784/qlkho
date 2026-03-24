import 'package:cloud_firestore/cloud_firestore.dart';

extension TimestampX on Timestamp {
  DateTime get asDateTime => toDate();
}

extension DateTimeToTimestampX on DateTime {
  Timestamp get asTimestamp => Timestamp.fromDate(this);
}

