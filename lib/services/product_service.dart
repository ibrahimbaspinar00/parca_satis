import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/product.dart';

class ProductService {
  static final ProductService _instance = ProductService._internal();
  factory ProductService() => _instance;
  ProductService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String _collection = 'products';

  Stream<List<Product>> get productsStream {
    return _firestore
        .collection(_collection)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Product.fromFirestore(doc))
            .toList());
  }

  Future<List<Product>> get products async {
    final snapshot = await _firestore
        .collection(_collection)
        .orderBy('createdAt', descending: true)
        .get();
    return snapshot.docs.map((doc) => Product.fromFirestore(doc)).toList();
  }

  Stream<List<Product>> get topSellingProductsStream {
    return _firestore
        .collection(_collection)
        .orderBy('salesCount', descending: true)
        .limit(10)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Product.fromFirestore(doc))
            .toList());
  }

  Future<List<Product>> get topSellingProducts async {
    final snapshot = await _firestore
        .collection(_collection)
        .orderBy('salesCount', descending: true)
        .limit(10)
        .get();
    return snapshot.docs.map((doc) => Product.fromFirestore(doc)).toList();
  }

  Future<int> get totalProducts async {
    final snapshot = await _firestore.collection(_collection).count().get();
    return snapshot.count ?? 0;
  }

  Future<int> get totalSales async {
    final snapshot = await _firestore.collection(_collection).get();
    int total = 0;
    for (final doc in snapshot.docs) {
      total += doc.data()['salesCount'] as int? ?? 0;
    }
    return total;
  }

  Future<double> get totalRevenue async {
    final snapshot = await _firestore.collection(_collection).get();
    double total = 0.0;
    for (final doc in snapshot.docs) {
      final price = (doc.data()['price'] as num?)?.toDouble() ?? 0.0;
      final salesCount = doc.data()['salesCount'] as int? ?? 0;
      total += (price * salesCount);
    }
    return total;
  }

  Future<void> addProduct(Product product) async {
    await _firestore
        .collection(_collection)
        .doc(product.id)
        .set(product.toFirestore());
  }

  Future<void> updateProduct(Product updatedProduct) async {
    await _firestore
        .collection(_collection)
        .doc(updatedProduct.id)
        .update(updatedProduct.toFirestore());
  }

  Future<void> deleteProduct(String id) async {
    await _firestore.collection(_collection).doc(id).delete();
  }

  Future<Product?> getProductById(String id) async {
    final doc = await _firestore.collection(_collection).doc(id).get();
    if (doc.exists) {
      return Product.fromFirestore(doc);
    }
    return null;
  }

  Future<List<Product>> getProductsByCategory(String categoryId) async {
    final snapshot = await _firestore
        .collection(_collection)
        .where('categoryId', isEqualTo: categoryId)
        .get();
    return snapshot.docs.map((doc) => Product.fromFirestore(doc)).toList();
  }

  // Demo veri yok - tamamen Firebase'den çalışıyor
  Future<void> initializeSampleData() async {
    // Boş - hiçbir demo veri eklenmiyor
  }
}
