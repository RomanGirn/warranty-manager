import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_profile.dart';

/// Контракт репозиторію для колекції `users` у Cloud Firestore.
abstract interface class UserProfileRepository {
  Future<UserProfileModel?> getProfile(String uid);
  Future<void> saveProfile(UserProfileModel profile, {bool isNew = false});
  Future<void> updateSettings(
    String uid, {
    String? language,
    int? themeIndex,
    bool? pushEnabled,
    bool? emailReminders,
    bool? monthlyReport,
  });
  Future<void> updatePhotoUrl(String uid, String photoUrl);
  Future<void> deleteProfile(String uid);
}

class FirestoreUserProfileRepository implements UserProfileRepository {
  final FirebaseFirestore _firestore;

  FirestoreUserProfileRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _usersCol =>
      _firestore.collection('users');

  @override
  Future<UserProfileModel?> getProfile(String uid) async {
    final doc = await _usersCol.doc(uid).get();
    if (!doc.exists) return null;
    return UserProfileModel.fromFirestore(doc);
  }

  @override
  Future<void> saveProfile(UserProfileModel profile, {bool isNew = false}) async {
    await _usersCol.doc(profile.uid).set(
          profile.toFirestore(isNew: isNew),
          SetOptions(merge: true),
        );
  }

  @override
  Future<void> updateSettings(
    String uid, {
    String? language,
    int? themeIndex,
    bool? pushEnabled,
    bool? emailReminders,
    bool? monthlyReport,
  }) async {
    final data = <String, dynamic>{
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (language != null) data['language'] = language;
    if (themeIndex != null) data['themeIndex'] = themeIndex;
    if (pushEnabled != null) data['pushEnabled'] = pushEnabled;
    if (emailReminders != null) data['emailReminders'] = emailReminders;
    if (monthlyReport != null) data['monthlyReport'] = monthlyReport;

    await _usersCol.doc(uid).set(data, SetOptions(merge: true));
  }

  @override
  Future<void> updatePhotoUrl(String uid, String photoUrl) async {
    await _usersCol.doc(uid).set({
      'photoUrl': photoUrl,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  @override
  Future<void> deleteProfile(String uid) async {
    await _usersCol.doc(uid).delete();
  }
}
