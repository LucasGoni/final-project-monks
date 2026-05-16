import 'package:cloud_firestore/cloud_firestore.dart';

class SearchResultItem {
  final String id;
  final String title;
  final String location;

  final DocumentSnapshot? snapshot;

  SearchResultItem({
    required this.id,
    required this.title,
    required this.location,
    this.snapshot,
  });
}