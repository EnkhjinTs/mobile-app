import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Сүүлийн хайлтууд. Нэвтэрсэн бол Firestore-д (users/{uid}/meta/search),
/// нэвтрээгүй бол апп ажиллаж байх хугацаанд санах ойд хадгална.
class SearchHistory {
  static const _max = 8;
  static final _memory = <String>[];

  static DocumentReference<Map<String, dynamic>>? get _doc {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;
    return FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('meta')
        .doc('search');
  }

  static Future<List<String>> load() async {
    final doc = _doc;
    if (doc == null) return List.of(_memory);
    try {
      final snap = await doc.get();
      final list = (snap.data()?['recent'] as List<dynamic>?) ?? [];
      return list.map((e) => '$e').toList();
    } catch (_) {
      return List.of(_memory);
    }
  }

  static Future<List<String>> add(String query, List<String> current) async {
    final q = query.trim();
    if (q.isEmpty) return current;
    final list = [
      q,
      ...current.where((x) => x.toLowerCase() != q.toLowerCase()),
    ].take(_max).toList();
    await _save(list);
    return list;
  }

  static Future<List<String>> remove(String query, List<String> current) async {
    final list = current.where((x) => x != query).toList();
    await _save(list);
    return list;
  }

  static Future<void> _save(List<String> list) async {
    _memory
      ..clear()
      ..addAll(list);
    final doc = _doc;
    if (doc == null) return;
    try {
      await doc.set({'recent': list});
    } catch (_) {
      // Хадгалж чадаагүй ч хайлт ажиллана.
    }
  }
}
