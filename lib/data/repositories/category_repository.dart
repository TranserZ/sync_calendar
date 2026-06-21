import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/category_model.dart';
import '../../core/constants/app_constants.dart';

class CategoryRepository {
  final FirebaseFirestore _firestore;
  final Box _box;

  CategoryRepository({required FirebaseFirestore firestore, required Box box})
      : _firestore = firestore,
        _box = box;

  CollectionReference<Map<String, dynamic>> _col(String uid) => _firestore
      .collection(AppConstants.categoriesCol)
      .doc(uid)
      .collection('items');

  Stream<List<CategoryModel>> watchCategories(String uid) {
    return _col(uid).snapshots().map(
          (snap) => snap.docs.map(CategoryModel.fromFirestore).toList(),
        );
  }

  Future<void> addCategory(String uid, CategoryModel cat) async {
    await _col(uid).doc(cat.id).set(cat.toFirestore());
    _box.put(cat.id, cat.toHive());
  }

  Future<void> updateCategory(String uid, CategoryModel cat) async {
    await _col(uid).doc(cat.id).update(cat.toFirestore());
    _box.put(cat.id, cat.toHive());
  }

  Future<void> deleteCategory(String uid, String catId) async {
    await _col(uid).doc(catId).delete();
    _box.delete(catId);
  }

  Future<void> initDefaults(String uid) async {
    final snap = await _col(uid).get();
    if (snap.docs.isEmpty) {
      for (final cat in CategoryModel.defaults(uid)) {
        await addCategory(uid, cat);
      }
    }
  }

  List<CategoryModel> getCached() {
    return _box.values.whereType<Map>().map(CategoryModel.fromHive).toList();
  }
}
