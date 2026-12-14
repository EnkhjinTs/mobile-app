import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../common.dart';

/// Хэрэглэгчийн тохиргоо: users/{uid}/meta/settings
class SettingsService {
  static DocumentReference<Map<String, dynamic>> _doc(String uid) =>
      FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('meta')
          .doc('settings');

  /// Нэвтрэх үед хадгалсан горимыг ачаална.
  static Future<void> loadTheme(String uid) async {
    try {
      final snap = await _doc(uid).get();
      final dark = snap.data()?['darkMode'];
      if (dark is bool) {
        themeMode.value = dark ? ThemeMode.dark : ThemeMode.light;
      }
    } catch (_) {
      // Ачаалж чадаагүй бол одоогийн горим хэвээр.
    }
  }

  /// Горимыг шууд сольж, Firestore-д хадгална.
  static Future<void> setDark(String? uid, bool dark) async {
    themeMode.value = dark ? ThemeMode.dark : ThemeMode.light;
    if (uid == null) return;
    try {
      await _doc(uid).set({'darkMode': dark}, SetOptions(merge: true));
    } catch (_) {}
  }
}
