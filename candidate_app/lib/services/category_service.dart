import 'dart:io';
import '../models/category.dart';

class CategoryInUseException implements Exception {
  final String message;
  const CategoryInUseException(this.message);
  @override
  String toString() => message;
}

abstract class CategoryService {
  Stream<List<Category>> watchCategories();
  Future<void> addCategory(String name, File image);

  /// Throws [CategoryInUseException] if any exam still uses the category.
  Future<void> deleteCategory(String categoryId);
}
