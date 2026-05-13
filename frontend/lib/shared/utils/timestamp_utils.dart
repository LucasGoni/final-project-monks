
import 'package:cloud_firestore/cloud_firestore.dart';

String formatTimestamp(dynamic value) {
  if (value == null) return '';

  if (value is Timestamp) {
    final date = value.toDate();
    return '${date.day}/${date.month}/${date.year}';
  }

  return '';
}

String formatTimestampWithTime(dynamic value) {
  if (value == null) return '';

  if (value is Timestamp) {
    final date = value.toDate();
    final hours = date.hour.toString().padLeft(2, '0');
    final minutes = date.minute.toString().padLeft(2, '0');
    return '${date.day}/${date.month}/${date.year} $hours:$minutes';
  }

  return '';
}
