import 'package:cloud_firestore/cloud_firestore.dart';

/// Модель профілю користувача для колекції `users/{uid}` у Cloud Firestore.
class UserProfileModel {
  final String uid;
  final String firstName;
  final String lastName;
  final String email;
  final String phone;
  final String? photoUrl;
  final String language;
  final int themeIndex;
  final bool pushEnabled;
  final bool emailReminders;
  final bool monthlyReport;
  final String registrationDate;

  const UserProfileModel({
    required this.uid,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.phone,
    this.photoUrl,
    this.language = 'Українська UA',
    this.themeIndex = 0,
    this.pushEnabled = true,
    this.emailReminders = true,
    this.monthlyReport = false,
    this.registrationDate = '',
  });

  String get fullName => '${firstName.trim()} ${lastName.trim()}'.trim();

  UserProfileModel copyWith({
    String? firstName,
    String? lastName,
    String? email,
    String? phone,
    String? photoUrl,
    String? language,
    int? themeIndex,
    bool? pushEnabled,
    bool? emailReminders,
    bool? monthlyReport,
    String? registrationDate,
  }) {
    return UserProfileModel(
      uid: uid,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      photoUrl: photoUrl ?? this.photoUrl,
      language: language ?? this.language,
      themeIndex: themeIndex ?? this.themeIndex,
      pushEnabled: pushEnabled ?? this.pushEnabled,
      emailReminders: emailReminders ?? this.emailReminders,
      monthlyReport: monthlyReport ?? this.monthlyReport,
      registrationDate: registrationDate ?? this.registrationDate,
    );
  }

  Map<String, dynamic> toFirestore({bool isNew = false}) => {
        'uid': uid,
        'firstName': firstName,
        'lastName': lastName,
        'email': email,
        'phone': phone,
        'photoUrl': photoUrl,
        'language': language,
        'themeIndex': themeIndex,
        'pushEnabled': pushEnabled,
        'emailReminders': emailReminders,
        'monthlyReport': monthlyReport,
        'registrationDate': registrationDate,
        if (isNew) 'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

  factory UserProfileModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return UserProfileModel(
      uid: doc.id,
      firstName: data['firstName'] as String? ?? '',
      lastName: data['lastName'] as String? ?? '',
      email: data['email'] as String? ?? '',
      phone: data['phone'] as String? ?? '',
      photoUrl: data['photoUrl'] as String?,
      language: data['language'] as String? ?? 'Українська UA',
      themeIndex: data['themeIndex'] as int? ?? 0,
      pushEnabled: data['pushEnabled'] as bool? ?? true,
      emailReminders: data['emailReminders'] as bool? ?? true,
      monthlyReport: data['monthlyReport'] as bool? ?? false,
      registrationDate: data['registrationDate'] as String? ?? '',
    );
  }
}
