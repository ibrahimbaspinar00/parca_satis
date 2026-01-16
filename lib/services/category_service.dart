import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/category.dart';

class CategoryService {
  static final CategoryService _instance = CategoryService._internal();
  factory CategoryService() => _instance;
  CategoryService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String _collection = 'categories';

  Stream<List<Category>> get categoriesStream {
    return _firestore
        .collection(_collection)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Category.fromFirestore(doc))
            .toList());
  }

  Future<List<Category>> get categories async {
    final snapshot = await _firestore
        .collection(_collection)
        .orderBy('createdAt', descending: true)
        .get();
    return snapshot.docs.map((doc) => Category.fromFirestore(doc)).toList();
  }

  Future<int> get totalCategories async {
    final snapshot = await _firestore.collection(_collection).count().get();
    return snapshot.count ?? 0;
  }

  Future<void> addCategory(Category category) async {
    await _firestore
        .collection(_collection)
        .doc(category.id)
        .set(category.toFirestore());
  }

  Future<void> updateCategory(Category updatedCategory) async {
    await _firestore
        .collection(_collection)
        .doc(updatedCategory.id)
        .update(updatedCategory.toFirestore());
  }

  Future<void> deleteCategory(String id) async {
    await _firestore.collection(_collection).doc(id).delete();
  }

  Future<Category?> getCategoryById(String id) async {
    final doc = await _firestore.collection(_collection).doc(id).get();
    if (doc.exists) {
      return Category.fromFirestore(doc);
    }
    return null;
  }

  Future<Category?> getCategoryByName(String name) async {
    final snapshot = await _firestore
        .collection(_collection)
        .where('name', isEqualTo: name)
        .limit(1)
        .get();
    if (snapshot.docs.isNotEmpty) {
      return Category.fromFirestore(snapshot.docs.first);
    }
    return null;
  }

  // Demo veri yok - tamamen Firebase'den çalışıyor
  Future<void> initializeSampleData() async {
    // Boş - hiçbir demo veri eklenmiyor
  }
}
