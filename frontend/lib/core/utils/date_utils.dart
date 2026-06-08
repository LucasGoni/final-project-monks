import 'package:cloud_firestore/cloud_firestore.dart';

DateTime? _coerceDate(dynamic value) {
  if (value == null) return null;
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  return null;
}

String formatTimestamp(dynamic value) {
  final date = _coerceDate(value);
  if (date == null) return '';

  final String day = date.day.toString();
  final String month = date.month.toString();
  final String year = date.year.toString();

  return '$day/$month/$year';
}

String formatTimestampWithTime(dynamic value) {
  final date = _coerceDate(value);
  if (date == null) return '';

  final String day = date.day.toString();
  final String month = date.month.toString();
  final String year = date.year.toString();

  final String hour = date.hour.toString().padLeft(2, '0');
  final String minute = date.minute.toString().padLeft(2, '0');

  return '$day/$month/$year $hour:$minute';
}
