import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/student_profile.dart';
import '../models/user_profile.dart';

/// Service responsible for reading and updating `student_profiles/{uid}`
/// in Cloud Firestore without modifying protected authentication or role fields.
class StudentProfileService {
  StudentProfileService({FirebaseFirestore? firestore})
      : _firestore = firestore;

  final FirebaseFirestore? _firestore;

  FirebaseFirestore get _db => _firestore ?? FirebaseFirestore.instance;

  /// Loads the student's profile from `student_profiles/{uid}`.
  /// Falls back to fields from the authenticated `UserProfile` if the
  /// extended profile document has not yet been created.
  Future<StudentProfile> loadProfile(UserProfile user) async {
    try {
      final doc = await _db
          .collection('student_profiles')
          .doc(user.uid)
          .get()
          .timeout(const Duration(seconds: 8));
      if (doc.exists && doc.data() != null) {
        return StudentProfile.fromFirestore(
          doc.data()!,
          fallbackUser: user,
        );
      }
    } catch (_) {
      // Fall back gracefully when offline, timed out, or before rules/document exist.
    }
    return StudentProfile.fromUserProfile(user);
  }

  /// Saves permitted student profile data to `student_profiles/{uid}` and
  /// syncs allowed summary fields to `users/{uid}`.
  ///
  /// Never writes passwords, role, uid, email, accountStatus, approvalStatus,
  /// or assignedStaffAdvisorUid.
  Future<void> saveProfile(StudentProfile profile) async {
    final data = profile.toFirestoreMap();
    await _db
        .collection('student_profiles')
        .doc(profile.userId)
        .set(data, SetOptions(merge: true))
        .timeout(const Duration(seconds: 10));

    // Sync permitted fields back to users/{uid} so registration/auth views stay aligned.
    final allowedUserUpdates = <String, dynamic>{
      'name': profile.fullName.trim(),
      'phoneNumber': profile.phoneNumber.trim(),
      'dateOfBirth': profile.dateOfBirth.trim(),
      'department': profile.department.trim(),
      'batch': profile.academicYear.trim(),
      if (profile.currentSemester != null)
        'currentSemester': profile.currentSemester,
      if (profile.cgpa != null) 'cgpa': profile.cgpa,
      'skills': profile.skills,
      'interests': profile.interests,
      'updatedAt': DateTime.now().toUtc().toIso8601String(),
    };

    try {
      await _db
          .collection('users')
          .doc(profile.userId)
          .update(allowedUserUpdates)
          .timeout(const Duration(seconds: 8));
    } catch (_) {
      // If users/{uid} update is blocked by a strict field validation (e.g. phone format),
      // student_profiles/{uid} still holds the saved profile.
    }
  }

  /// Resolves the assigned Staff Advisor's display name from the public
  /// `staff_advisor_directory/{advisorUid}` collection.
  Future<String?> fetchStaffAdvisorName(String? advisorUid) async {
    if (advisorUid == null || advisorUid.trim().isEmpty) return null;
    try {
      final doc = await _db
          .collection('staff_advisor_directory')
          .doc(advisorUid)
          .get()
          .timeout(const Duration(seconds: 6));
      if (doc.exists && doc.data() != null) {
        final name = doc.data()!['name'] as String?;
        final dept = doc.data()!['department'] as String?;
        if (name != null && name.trim().isNotEmpty) {
          return (dept != null && dept.isNotEmpty) ? '$name ($dept)' : name;
        }
      }
    } catch (_) {
      return null;
    }
    return null;
  }
}
