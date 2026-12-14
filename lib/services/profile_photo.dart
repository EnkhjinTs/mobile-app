import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

/// Профайлын зураг. Камер эсвэл галерейгаас сонгоод жижигрүүлж,
/// Firestore-д base64 текст болгон хадгална: users/{uid}/meta/profile
/// (Firebase Storage төлбөртэй тул ашиглаагүй.)
class ProfilePhoto {
  /// Одоогийн зураг. Аватар, дээд цэс үүнийг сонсож шинэчлэгдэнэ.
  static final photo = ValueNotifier<Uint8List?>(null);

  static const _maxBytes = 600 * 1024;

  static DocumentReference<Map<String, dynamic>> _doc(String uid) =>
      FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('meta')
          .doc('profile');

  static Future<void> load(String uid) async {
    try {
      final snap = await _doc(uid).get();
      final data = snap.data()?['photo'];
      photo.value = data is String ? base64Decode(data) : null;
    } catch (_) {
      photo.value = null;
    }
  }

  static void clear() => photo.value = null;

  /// Зураг сонгоод хадгална. Хэрэглэгч болиулбал false буцаана.
  static Future<bool> pick(String uid, ImageSource source) async {
    final file = await ImagePicker().pickImage(
      source: source,
      maxWidth: 360,
      maxHeight: 360,
      imageQuality: 75,
      preferredCameraDevice: CameraDevice.front,
    );
    if (file == null) return false;

    final bytes = await file.readAsBytes();
    if (bytes.length > _maxBytes) {
      throw Exception('Зураг хэт том байна. Өөр зураг сонгоно уу.');
    }
    await _doc(uid).set({'photo': base64Encode(bytes)}, SetOptions(merge: true));
    photo.value = bytes;
    return true;
  }

  static Future<void> remove(String uid) async {
    await _doc(uid).set({'photo': FieldValue.delete()}, SetOptions(merge: true));
    photo.value = null;
  }
}
