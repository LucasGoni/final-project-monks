import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:monk_doc/shared/models/document_node.dart';

class SearchResultItem {
  final DocumentNode doc;
  final DocumentSnapshot? snapshot;

  SearchResultItem({
    required this.doc,
    this.snapshot,
  });
}
