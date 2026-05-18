import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:monk_doc/shared/models/document_node.dart';

class SearchResultItem {
  final DocumentNode doc;

  final DocumentSnapshot? snapshot;
  
  var id;
  
  var title;
  
  var location;

  SearchResultItem({
    required this.doc,
    required this.id,
    required this.title,
    required this.location,
    this.snapshot,
  });
}