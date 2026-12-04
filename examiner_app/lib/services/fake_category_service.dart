import 'dart:async';
import 'dart:io';
import '../models/category.dart';
import 'category_service.dart';

class FakeCategoryService implements CategoryService {
  final _changes = StreamController<void>.broadcast();
  final List<Category> _items = [
    Category(id: 'c1', name: 'Road Signs', createdAt: DateTime(2026, 1, 1)),
    Category(id: 'c2', name: 'Priority Rules', createdAt: DateTime(2026, 1, 2)),
    Category(id: 'c3', name: 'Parking', createdAt: DateTime(2026, 1, 3)),
  ];

  @override
  Stream<List<Category>> watchCategories() async* {
    await Future.delayed(const Duration(milliseconds: 500));
    yield List.of(_items);
    await for (final _ in _changes.stream) {
      yield List.of(_items);
    }
  }

  @override
  Future<void> addCategory(String name, File image) async {
    await Future.delayed(const Duration(milliseconds: 500));
    _items.add(Category(
        id: 'c${_items.length + 1}', name: name, createdAt: DateTime.now()));
    _changes.add(null);
  }

  /// 'c1' is "in use" so the error path can be tested.
  @override
  Future<void> deleteCategory(String categoryId) async {
    await Future.delayed(const Duration(milliseconds: 300));
    if (categoryId == 'c1') {
      throw const CategoryInUseException(
          'Cannot delete: exams still use this category.');
    }
    _items.removeWhere((c) => c.id == categoryId);
    _changes.add(null);
  }
}
