import 'dart:convert';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import '../constants.dart';
import '../models/category.dart';
import 'category_service.dart';

class FirebaseCategoryService implements CategoryService {
  final FirebaseFirestore _db;
  FirebaseCategoryService({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection(Col.categories);

  @override
  Stream<List<Category>> watchCategories() => _col
      .orderBy(F.name)
      .snapshots()
      .map((s) => s.docs.map((d) => Category.fromMap(d.data(), d.id)).toList());

  @override
  Future<void> addCategory(String name, File image) async {
    final b64 = await _compressToBase64(image);
    await _col.add(Category(
            id: '', name: name.trim(), imageBase64: b64, createdAt: DateTime.now())
        .toMap());
  }

  /// A Firestore document is limited to 1 MiB, so the image is shrunk to
  /// ~400px, JPEG quality 60, before base64 encoding (+33% size).
  Future<String> _compressToBase64(File file) async {
    final bytes = await FlutterImageCompress.compressWithFile(
      file.absolute.path,
      minWidth: 400,
      minHeight: 400,
      quality: 60,
      format: CompressFormat.jpeg,
    );
    if (bytes == null) throw Exception('Could not process the image.');
    if (bytes.length > 700 * 1024) {
      throw Exception('Image is too large even after compression.');
    }
    return base64Encode(bytes);
  }

  @override
  Future<void> deleteCategory(String categoryId) async {
    final used = await _db
        .collection(Col.exams)
        .where(F.categoryId, isEqualTo: categoryId)
        .limit(1)
        .get();
    if (used.docs.isNotEmpty) {
      throw const CategoryInUseException(
          'Cannot delete this category: some exams still use it. '
          'Delete those exams first.');
    }
    await _col.doc(categoryId).delete();
  }
}
