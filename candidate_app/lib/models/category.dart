import 'package:cloud_firestore/cloud_firestore.dart';
import '../constants.dart';

class Category {
  final String id;
  final String name;
  final String imageBase64; // compressed JPEG, '' if none
  final DateTime createdAt;

  const Category({
    required this.id,
    required this.name,
    this.imageBase64 = '',
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        F.name: name,
        F.imageBase64: imageBase64,
        F.createdAt: Timestamp.fromDate(createdAt),
      };

  factory Category.fromMap(Map<String, dynamic> m, String id) => Category(
        id: id,
        name: m[F.name] ?? '',
        imageBase64: m[F.imageBase64] ?? '',
        createdAt: (m[F.createdAt] as Timestamp?)?.toDate() ?? DateTime.now(),
      );
}
