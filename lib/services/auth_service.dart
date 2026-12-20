import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants/app_constants.dart';
import '../models/account_status.dart';
import '../models/user_profile.dart';
import '../models/user_role.dart';

/// Registration payload submitted by one of the five registration forms.
class RegistrationRequest {
  const RegistrationRequest({
    required this.role,
    required this.name,
    required this.email,
    required this.password,
    this.phoneNumber,
    this.dateOfBirth,
    this.department,
    this.batch,
    this.currentSemester,
    this.cgpa,
    this.skills = const [],
    this.interests = const [],
    this.assignedStaffAdvisorUid,
    this.assignedClass,
  });

  final UserRole role;
  final String name;
  final String email;
  final String password;
  final String? phoneNumber;
  final String? dateOfBirth;
  final String? department;
  final String? batch;
  final int? currentSemester;
  final double? cgpa;
  final List<String> skills;
  final List<String> interests;
  final String? assignedStaffAdvisorUid;
  final String? assignedClass;

  Map<String, dynamic> toBackendPayload() {
    return {
      'name': name.trim(),
      'email': email.trim().toLowerCase(),
      'password': password,
      'role': role.firestoreValue,
      if (phoneNumber != null) 'phoneNumber': phoneNumber,
      if (dateOfBirth != null) 'dateOfBirth': dateOfBirth,
      if (department != null) 'department': department,
      if (batch != null) 'batch': batch,
      if (currentSemester != null) 'currentSemester': currentSemester,
      if (cgpa != null) 'cgpa': cgpa,
      if (skills.isNotEmpty) 'skills': skills,
      if (interests.isNotEmpty) 'interests': interests,
      if (assignedStaffAdvisorUid != null)
        'assignedStaffAdvisorUid': assignedStaffAdvisorUid,
      if (assignedClass != null) 'assignedClass': assignedClass,
    };
  }
}

class AuthActionResult {
  const AuthActionResult({
    required this.success,
    required this.message,
    this.profile,
    this.isPendingApproval = false,
  });

  final bool success;
  final String message;
  final UserProfile? profile;
  final bool isPendingApproval;
}

class AuthServiceException implements Exception {
  const AuthServiceException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Abstract authentication repository to enable modular testing and Firebase integration.
abstract class AuthRepository {
  bool get isFirebaseReady;

  Future<UserProfile?> getCurrentUserProfile();

  Future<bool> getRememberMePreference();

  Future<String?> getRememberedEmail();

  Future<AuthActionResult> signIn({
    required String email,
    required String password,
    required bool rememberMe,
  });

  Future<AuthActionResult> registerUser(
    RegistrationRequest request, {
    UserProfile? actingAdmin,
  });

  Future<AuthActionResult> sendPasswordResetEmail(String email);

  Future<List<StaffAdvisorOption>> fetchApprovedStaffAdvisors({
    String? department,
    int? currentSemester,
  });

  Future<List<UserProfile>> fetchPendingApprovalsForApprover(
    UserProfile approver,
  );

  Future<AuthActionResult> reviewPendingRegistration({
    required UserProfile approver,
    required UserProfile targetUser,
    required bool approve,
    String? rejectionReason,
  });

  Future<void> signOut();
}

/// Production Firebase Authentication + Cloud Firestore + Python Backend repository.
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({
    required this.isFirebaseReady,
    http.Client? httpClient,
  }) : _httpClient = httpClient ?? http.Client();

  static const String _rememberMeKey = 'intellicareer_remember_me';
  static const String _rememberedEmailKey = 'intellicareer_remembered_email';
  static const Duration _requestTimeout = Duration(seconds: 15);

  @override
  final bool isFirebaseReady;

  final http.Client _httpClient;

  FirebaseAuth get _auth => FirebaseAuth.instance;
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  @override
  Future<bool> getRememberMePreference() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_rememberMeKey) ?? false;
  }

  @override
  Future<String?> getRememberedEmail() async {
    final prefs = await SharedPreferences.getInstance();
    final remember = prefs.getBool(_rememberMeKey) ?? false;
    if (!remember) return null;
    return prefs.getString(_rememberedEmailKey);
  }

  Future<void> _saveRememberPreference(bool rememberMe, String email) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_rememberMeKey, rememberMe);
    if (rememberMe) {
      await prefs.setString(_rememberedEmailKey, email.trim());
    } else {
      await prefs.remove(_rememberedEmailKey);
    }
  }

  void _ensureFirebaseConfigured() {
    if (!isFirebaseReady) {
      throw const AuthServiceException(
        'Firebase is not configured yet. Add your Firebase Web/Android configuration via flutterfire configure or --dart-define.',
      );
    }
  }

  @override
  Future<UserProfile?> getCurrentUserProfile() async {
    if (!isFirebaseReady) return null;
    final user = _auth.currentUser;
    if (user == null) return null;
    final snapshot = await _firestore
        .collection(AppConstants.usersCollection)
        .doc(user.uid)
        .get();
    if (!snapshot.exists || snapshot.data() == null) {
      return null;
    }
    final profile = UserProfile.fromMap(snapshot.data()!, documentId: snapshot.id);
    if (!profile.accountStatus.canAccessDashboard) {
      return null;
    }
    return profile;
  }

  @override
  Future<AuthActionResult> signIn({
    required String email,
    required String password,
    required bool rememberMe,
  }) async {
    try {
      _ensureFirebaseConfigured();

      if (kIsWeb) {
        await _auth.setPersistence(
          rememberMe ? Persistence.LOCAL : Persistence.SESSION,
        );
      }

      final credential = await _auth
          .signInWithEmailAndPassword(
            email: email.trim(),
            password: password,
          )
          .timeout(_requestTimeout);

      final uid = credential.user?.uid;
      if (uid == null) {
        return const AuthActionResult(
          success: false,
          message: 'Authentication succeeded but Firebase UID was missing.',
        );
      }

      final doc = await _firestore
          .collection(AppConstants.usersCollection)
          .doc(uid)
          .get()
          .timeout(_requestTimeout);

      if (!doc.exists || doc.data() == null) {
        await _auth.signOut();
        return const AuthActionResult(
          success: false,
          message:
              'Your account was authenticated, but your profile could not be found. Please contact the administrator for assistance.',
        );
      }

      final profile = UserProfile.fromMap(doc.data()!, documentId: doc.id);

      if (profile.accountStatus == AccountStatus.pending) {
        await _auth.signOut();
        return const AuthActionResult(
          success: false,
          isPendingApproval: true,
          message:
              'Your account is awaiting approval. You will be able to access your dashboard after approval.',
        );
      }

      if (profile.accountStatus == AccountStatus.rejected) {
        await _auth.signOut();
        return AuthActionResult(
          success: false,
          message: _rejectedStatusMessage(profile),
        );
      }

      if (profile.accountStatus == AccountStatus.suspended) {
        await _auth.signOut();
        return AuthActionResult(
          success: false,
          message:
              'Access denied: account status is ${profile.accountStatus.displayLabel}.',
        );
      }

      await _saveRememberPreference(rememberMe, email);
      return AuthActionResult(
        success: true,
        message: 'Login successful. Welcome back, ${profile.name}.',
        profile: profile,
      );
    } on FirebaseAuthException catch (e) {
      return AuthActionResult(
        success: false,
        message: _mapFirebaseAuthError(e),
      );
    } on TimeoutException {
      return const AuthActionResult(
        success: false,
        message:
            'Unable to connect to the server. Please check your internet connection and try again.',
      );
    } on FirebaseException catch (e) {
      return AuthActionResult(
        success: false,
        message: e.code == 'permission-denied'
            ? 'Permission denied while reading your profile. Please contact an Administrator.'
            : (e.message ?? 'Unable to load your profile from Firestore.'),
      );
    } on AuthServiceException catch (e) {
      return AuthActionResult(success: false, message: e.message);
    } catch (_) {
      return const AuthActionResult(
        success: false,
        message: 'Unable to sign in right now. Please try again.',
      );
    }
  }

  @override
  Future<AuthActionResult> registerUser(
    RegistrationRequest request, {
    UserProfile? actingAdmin,
  }) async {
    try {
      final isActingAdmin = actingAdmin != null &&
          actingAdmin.role == UserRole.administrator &&
          actingAdmin.accountStatus == AccountStatus.approved;

      _ensureFirebaseConfigured();

      // Only Administrator and Placement Coordinator provisioning uses the Admin backend workflow.
      // Student, Student Coordinator, and Staff Advisor registrations ALWAYS start as pending
      // and must be approved by their designated Staff Advisor or Placement Coordinator.
      if (isActingAdmin &&
          (request.role == UserRole.administrator ||
              request.role == UserRole.placementCoordinator)) {
        return await _provisionViaBackend(request);
      }

      // Validate assigned Staff Advisor for Student & Student Coordinator registrations.
      if (request.role == UserRole.student ||
          request.role == UserRole.studentCoordinator) {
        final advisorUid = request.assignedStaffAdvisorUid;
        if (advisorUid == null || advisorUid.isEmpty) {
          return const AuthActionResult(
            success: false,
            message: 'Please select an approved Staff Advisor.',
          );
        }
        final advisorDoc = await _firestore
            .collection(AppConstants.staffAdvisorsCollection)
            .doc(advisorUid)
            .get()
            .timeout(_requestTimeout);
        final advisorData = advisorDoc.data();
        if (advisorDoc.exists &&
            advisorData != null &&
            (advisorData['role'] != UserRole.staffAdvisor.firestoreValue ||
                advisorData['accountStatus'] !=
                    AccountStatus.approved.firestoreValue)) {
          return const AuthActionResult(
            success: false,
            message:
                'Selected Staff Advisor must be an approved Staff Advisor account.',
          );
        }
      }

      User? createdUser;
      try {
        final credential = await _auth
            .createUserWithEmailAndPassword(
              email: request.email.trim(),
              password: request.password,
            )
            .timeout(_requestTimeout);
        createdUser = credential.user;
      } on FirebaseAuthException catch (e) {
        if (e.code == 'email-already-in-use') {
          // Safe recovery check: if a previous registration created the Auth
          // account but failed to write the Firestore profile, complete it
          // using the preserved Firebase UID without creating a duplicate.
          try {
            final existingCred = await _auth
                .signInWithEmailAndPassword(
                  email: request.email.trim(),
                  password: request.password,
                )
                .timeout(_requestTimeout);
            final existingUser = existingCred.user;
            if (existingUser != null) {
              final existingDoc = await _firestore
                  .collection(AppConstants.usersCollection)
                  .doc(existingUser.uid)
                  .get()
                  .timeout(_requestTimeout);
              if (!existingDoc.exists) {
                createdUser = existingUser;
              } else {
                await _auth.signOut().timeout(const Duration(seconds: 5));
                return AuthActionResult(
                  success: false,
                  message: _mapFirebaseAuthError(e),
                );
              }
            }
          } on FirebaseAuthException {
            return AuthActionResult(
              success: false,
              message: _mapFirebaseAuthError(e),
            );
          } catch (_) {
            try {
              await _auth.signOut().timeout(const Duration(seconds: 5));
            } catch (_) {}
            return AuthActionResult(
              success: false,
              message: _mapFirebaseAuthError(e),
            );
          }
        } else {
          rethrow;
        }
      }

      final uid = createdUser?.uid;
      if (uid == null || createdUser == null) {
        return const AuthActionResult(
          success: false,
          message: 'Registration failed: missing Firebase UID.',
        );
      }

      try {
        await createdUser
            .updateDisplayName(request.name.trim())
            .timeout(const Duration(seconds: 8));
      } catch (e) {
        debugPrint('Display name update skipped: $e');
      }

      final profile = UserProfile(
        uid: uid,
        name: request.name.trim(),
        email: request.email.trim().toLowerCase(),
        role: request.role,
        accountStatus: AccountStatus.pending,
        approvalStatus: AccountStatus.pending.firestoreValue,
        phoneNumber: request.phoneNumber,
        createdAt: DateTime.now().toUtc(),
        updatedAt: DateTime.now().toUtc(),
        emailVerified: createdUser.emailVerified,
        dateOfBirth: request.dateOfBirth,
        department: request.department,
        batch: request.batch,
        currentSemester: request.currentSemester,
        cgpa: request.cgpa,
        skills: request.skills,
        interests: request.interests,
        assignedStaffAdvisorUid: request.assignedStaffAdvisorUid,
        assignedClass: request.assignedClass,
      );

      try {
        await _firestore
            .collection(AppConstants.usersCollection)
            .doc(uid)
            .set(
              profile.toFirestoreMap(
                serverTimestamp: FieldValue.serverTimestamp(),
              ),
            )
            .timeout(_requestTimeout);
      } catch (firestoreError) {
        // Preserve the original Firebase UID (do not delete the Auth account).
        // Sign out so the user does not retain an incomplete session; retrying
        // with the same email and password will safely complete their profile.
        try {
          await _auth.signOut().timeout(const Duration(seconds: 5));
        } catch (_) {}

        const recoveryNote =
            'Your authentication account (UID preserved) was created, and you can safely tap Create Account again with the same email and password to complete your profile.';

        if (firestoreError is TimeoutException) {
          return const AuthActionResult(
            success: false,
            message:
                'Saving your profile to Firestore timed out. $recoveryNote',
          );
        }
        if (firestoreError is FirebaseException) {
          final detail = firestoreError.code == 'permission-denied'
              ? 'Firestore blocked saving your profile (permission denied). Ensure your selected Staff Advisor is approved and security rules are deployed.'
              : 'Firestore could not save your profile (${firestoreError.code}): ${firestoreError.message ?? 'unknown error'}.';
          return AuthActionResult(
            success: false,
            message: '$detail $recoveryNote',
          );
        }
        return AuthActionResult(
          success: false,
          message:
              'Registration could not save your profile: $firestoreError. $recoveryNote',
        );
      }

      // Fire-and-forget email verification so it never delays registration completion.
      unawaited(
        createdUser.sendEmailVerification().catchError((Object e) {
          debugPrint('Email verification send skipped: $e');
        }),
      );

      // Pending accounts must never retain an active dashboard session.
      try {
        await _auth.signOut().timeout(const Duration(seconds: 5));
      } catch (e) {
        debugPrint('Post-registration signOut warning: $e');
      }

      return AuthActionResult(
        success: true,
        isPendingApproval: true,
        profile: profile,
        message:
            'Registration submitted successfully. Your account is awaiting approval. ${_pendingStatusMessageForRole(request.role)}',
      );
    } on FirebaseAuthException catch (e) {
      return AuthActionResult(
        success: false,
        message: _mapFirebaseAuthError(e),
      );
    } on TimeoutException {
      return const AuthActionResult(
        success: false,
        message:
            'Registration timed out while contacting Firebase. Please check your internet connection and try again.',
      );
    } on FirebaseException catch (e) {
      return AuthActionResult(
        success: false,
        message: e.code == 'permission-denied'
            ? 'Your account was created, but Firestore blocked saving your profile (permission denied). Please contact the Administrator.'
            : 'Registration could not save your profile: ${e.message ?? e.code}',
      );
    } on AuthServiceException catch (e) {
      return AuthActionResult(success: false, message: e.message);
    } catch (e) {
      return AuthActionResult(
        success: false,
        message: 'Registration failed: ${e.toString()}',
      );
    }
  }

  Future<AuthActionResult> _provisionViaBackend(
    RegistrationRequest request,
  ) async {
    final idToken = await _auth.currentUser?.getIdToken();
    if (idToken == null || idToken.isEmpty) {
      return const AuthActionResult(
        success: false,
        message: 'Administrator session token unavailable.',
      );
    }

    final baseUrl = AppConstants.resolvedBackendBaseUrl;
    final uri = Uri.parse('$baseUrl/api/admin/provision-user');
    try {
      final response = await _httpClient
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $idToken',
            },
            body: jsonEncode(request.toBackendPayload()),
          )
          .timeout(_requestTimeout);

      if (response.statusCode == 201) {
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        final createdProfile = UserProfile.fromMap(body);
        return AuthActionResult(
          success: true,
          profile: createdProfile,
          message:
              '${request.role.displayName} account provisioned and approved successfully.',
        );
      }

      String detail = 'Backend provisioning failed (${response.statusCode}).';
      try {
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        if (body['detail'] != null) {
          detail = body['detail'].toString();
        }
      } catch (_) {}

      return AuthActionResult(success: false, message: detail);
    } on TimeoutException {
      return AuthActionResult(
        success: false,
        message:
            'Timed out connecting to the IntelliCareer backend at $baseUrl. Ensure the Python backend server is running.',
      );
    } on http.ClientException catch (e) {
      return AuthActionResult(
        success: false,
        message:
            'Unable to reach the IntelliCareer backend at $baseUrl (${e.message}). Ensure the Python FastAPI server is running and CORS is configured.',
      );
    }
  }

  @override
  Future<AuthActionResult> sendPasswordResetEmail(String email) async {
    try {
      _ensureFirebaseConfigured();
      await _auth.sendPasswordResetEmail(email: email.trim());
      return const AuthActionResult(
        success: true,
        message:
            'Password reset instructions have been sent to your registered email address.',
      );
    } on FirebaseAuthException catch (e) {
      return AuthActionResult(
        success: false,
        message: _mapFirebaseAuthError(e),
      );
    } on AuthServiceException catch (e) {
      return AuthActionResult(success: false, message: e.message);
    } catch (_) {
      return const AuthActionResult(
        success: false,
        message: 'Unable to send password reset email right now.',
      );
    }
  }

  @override
  Future<List<StaffAdvisorOption>> fetchApprovedStaffAdvisors({
    String? department,
    int? currentSemester,
  }) async {
    _ensureFirebaseConfigured();

    try {
      final directorySnapshot = await _firestore
          .collection(AppConstants.staffAdvisorsCollection)
          .where('role', isEqualTo: UserRole.staffAdvisor.firestoreValue)
          .where(
            'accountStatus',
            isEqualTo: AccountStatus.approved.firestoreValue,
          )
          .get()
          .timeout(_requestTimeout);

      final advisors = directorySnapshot.docs
          .map(
            (doc) => StaffAdvisorOption.fromMap(
              doc.data(),
              documentId: doc.id,
            ),
          )
          .where((a) => a.uid.isNotEmpty && a.name.isNotEmpty)
          .toList();

      if (advisors.isEmpty && _auth.currentUser != null) {
        final usersSnapshot = await _firestore
            .collection(AppConstants.usersCollection)
            .where('role', isEqualTo: UserRole.staffAdvisor.firestoreValue)
            .where(
              'accountStatus',
              isEqualTo: AccountStatus.approved.firestoreValue,
            )
            .get()
            .timeout(_requestTimeout);

        advisors.addAll(
          usersSnapshot.docs.map(
            (doc) => StaffAdvisorOption.fromUserProfile(
              UserProfile.fromMap(doc.data(), documentId: doc.id),
            ),
          ),
        );
      }

      final expectedAssignedClass =
          AppConstants.getAssignedClassFor(department, currentSemester);
      final filtered = advisors.where((advisor) {
        if (department != null && advisor.department != department) {
          return false;
        }
        if (expectedAssignedClass != null &&
            (advisor.assignedClass ?? '').trim() != expectedAssignedClass) {
          return false;
        }
        return true;
      }).toList();

      filtered.sort(
        (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      );
      return filtered;
    } on TimeoutException {
      throw const AuthServiceException(
        'Timed out while fetching approved Staff Advisors from Firestore. Please check your connection and tap Refresh.',
      );
    } on FirebaseException catch (e) {
      throw AuthServiceException(_mapFirestoreAdvisorError(e));
    }
  }

  String _mapFirestoreAdvisorError(FirebaseException e) {
    switch (e.code) {
      case 'permission-denied':
        return 'Firestore permission denied while reading approved Staff Advisors. Ensure updated Firestore security rules are deployed.';
      case 'failed-precondition':
        return 'Firestore index missing for Staff Advisors query. Please deploy firestore.indexes.json.';
      case 'unavailable':
        return 'Cloud Firestore is temporarily unavailable. Check your internet connection and tap Refresh.';
      default:
        return 'Unable to fetch approved Staff Advisors (${e.code}): ${e.message ?? 'unknown error'}';
    }
  }

  @override
  Future<List<UserProfile>> fetchPendingApprovalsForApprover(
    UserProfile approver,
  ) async {
    if (!isFirebaseReady ||
        approver.accountStatus != AccountStatus.approved) {
      return const [];
    }

    try {
      if (approver.role == UserRole.staffAdvisor) {
        // Query student and student_coordinator separately with explicit role
        // filters so Firestore security rules (resource.data.role in [...])
        // can validate the query without permission-denied.
        final results = await Future.wait([
          _firestore
              .collection(AppConstants.usersCollection)
              .where('assignedStaffAdvisorUid', isEqualTo: approver.uid)
              .where('role', isEqualTo: UserRole.student.firestoreValue)
              .where(
                'accountStatus',
                isEqualTo: AccountStatus.pending.firestoreValue,
              )
              .get()
              .timeout(_requestTimeout),
          _firestore
              .collection(AppConstants.usersCollection)
              .where('assignedStaffAdvisorUid', isEqualTo: approver.uid)
              .where(
                'role',
                isEqualTo: UserRole.studentCoordinator.firestoreValue,
              )
              .where(
                'accountStatus',
                isEqualTo: AccountStatus.pending.firestoreValue,
              )
              .get()
              .timeout(_requestTimeout),
        ]);

        final byUid = <String, UserProfile>{};
        for (final snapshot in results) {
          for (final doc in snapshot.docs) {
            final profile = UserProfile.fromMap(doc.data(), documentId: doc.id);
            byUid[profile.uid] = profile;
          }
        }
        return byUid.values.toList();
      }

      if (approver.role == UserRole.placementCoordinator) {
        final snapshot = await _firestore
            .collection(AppConstants.usersCollection)
            .where('role', isEqualTo: UserRole.staffAdvisor.firestoreValue)
            .where(
              'accountStatus',
              isEqualTo: AccountStatus.pending.firestoreValue,
            )
            .get()
            .timeout(_requestTimeout);

        return snapshot.docs
            .map((doc) => UserProfile.fromMap(doc.data(), documentId: doc.id))
            .toList();
      }

      if (approver.role == UserRole.administrator) {
        final results = await Future.wait([
          _firestore
              .collection(AppConstants.usersCollection)
              .where('role', isEqualTo: UserRole.administrator.firestoreValue)
              .where(
                'accountStatus',
                isEqualTo: AccountStatus.pending.firestoreValue,
              )
              .get()
              .timeout(_requestTimeout),
          _firestore
              .collection(AppConstants.usersCollection)
              .where(
                'role',
                isEqualTo: UserRole.placementCoordinator.firestoreValue,
              )
              .where(
                'accountStatus',
                isEqualTo: AccountStatus.pending.firestoreValue,
              )
              .get()
              .timeout(_requestTimeout),
        ]);

        final byUid = <String, UserProfile>{};
        for (final snapshot in results) {
          for (final doc in snapshot.docs) {
            final profile = UserProfile.fromMap(doc.data(), documentId: doc.id);
            byUid[profile.uid] = profile;
          }
        }
        return byUid.values.toList();
      }

      return const [];
    } on TimeoutException {
      throw const AuthServiceException(
        'Unable to connect to Firestore. Please check your internet connection and try again.',
      );
    } on FirebaseException catch (e) {
      switch (e.code) {
        case 'permission-denied':
          throw const AuthServiceException(
            'Permission denied while loading assigned registration requests. Please check your account permissions and Firestore security rules.',
          );
        case 'unavailable':
          throw const AuthServiceException(
            'Unable to connect to Firestore. Please check your internet connection and try again.',
          );
        case 'failed-precondition':
          throw AuthServiceException(
            'Missing Firestore composite index for pending requests query: ${e.message ?? e.code}',
          );
        default:
          throw AuthServiceException(
            'Unable to load pending registration requests (${e.code}): ${e.message ?? 'unknown error'}',
          );
      }
    }
  }

  @override
  Future<AuthActionResult> reviewPendingRegistration({
    required UserProfile approver,
    required UserProfile targetUser,
    required bool approve,
    String? rejectionReason,
  }) async {
    try {
      _ensureFirebaseConfigured();

      final currentAuthUser = _auth.currentUser;
      if (currentAuthUser == null || currentAuthUser.uid != approver.uid) {
        return const AuthActionResult(
          success: false,
          message: 'Your login session has expired. Please sign in again.',
        );
      }

      final authError = validateApprovalPermission(
        approver: approver,
        targetUser: targetUser,
      );
      if (authError != null) {
        return AuthActionResult(success: false, message: authError);
      }

      final targetDocRef = _firestore
          .collection(AppConstants.usersCollection)
          .doc(targetUser.uid);
      final latestTargetSnap = await targetDocRef.get().timeout(_requestTimeout);
      if (!latestTargetSnap.exists || latestTargetSnap.data() == null) {
        return const AuthActionResult(
          success: false,
          message: 'This registration record no longer exists in Firestore.',
        );
      }
      final latestTarget = UserProfile.fromMap(
        latestTargetSnap.data()!,
        documentId: latestTargetSnap.id,
      );
      if (latestTarget.accountStatus != AccountStatus.pending) {
        return AuthActionResult(
          success: false,
          message:
              'This registration has already been ${latestTarget.accountStatus.displayLabel.toLowerCase()}. Refreshing list.',
        );
      }

      final newStatus =
          approve ? AccountStatus.approved : AccountStatus.rejected;
      final trimmedReason = rejectionReason?.trim();

      final batch = _firestore.batch();
      batch.update(targetDocRef, {
        'accountStatus': newStatus.firestoreValue,
        'approvalStatus': newStatus.firestoreValue,
        'approvedByUid': approver.uid,
        'approvedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'rejectionReason': approve
            ? null
            : (trimmedReason != null && trimmedReason.isNotEmpty
                ? trimmedReason
                : null),
      });

      // Atomically keep the public Staff Advisor directory synchronized on approval/rejection.
      if (targetUser.role == UserRole.staffAdvisor) {
        final directoryRef = _firestore
            .collection(AppConstants.staffAdvisorsCollection)
            .doc(targetUser.uid);
        if (approve) {
          batch.set(directoryRef, {
            'uid': targetUser.uid,
            'name': latestTarget.name,
            'department': latestTarget.department ?? '',
            'assignedClass': latestTarget.assignedClass ?? '',
            'role': UserRole.staffAdvisor.firestoreValue,
            'accountStatus': AccountStatus.approved.firestoreValue,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        } else {
          batch.delete(directoryRef);
        }
      }

      await batch.commit().timeout(_requestTimeout);

      final updated = latestTarget.copyWith(
        accountStatus: newStatus,
        approvalStatus: newStatus.firestoreValue,
        approvedByUid: approver.uid,
        approvedAt: DateTime.now().toUtc(),
        rejectionReason: approve ? null : trimmedReason,
      );

      return AuthActionResult(
        success: true,
        profile: updated,
        message: approve
            ? '${latestTarget.name} (${latestTarget.role.displayName}) has been approved.'
            : '${latestTarget.name} (${latestTarget.role.displayName}) registration was rejected.',
      );
    } on TimeoutException {
      return const AuthActionResult(
        success: false,
        message:
            'Timed out while updating approval status in Firestore. Please check your connection and try again.',
      );
    } on FirebaseException catch (e) {
      String detail;
      if (e.code == 'permission-denied') {
        var directoryRuleMissing = false;
        try {
          await _firestore
              .collection(AppConstants.staffAdvisorsCollection)
              .where('role', isEqualTo: UserRole.staffAdvisor.firestoreValue)
              .where(
                'accountStatus',
                isEqualTo: AccountStatus.approved.firestoreValue,
              )
              .limit(1)
              .get()
              .timeout(const Duration(seconds: 5));
        } on FirebaseException catch (probeError) {
          if (probeError.code == 'permission-denied') {
            directoryRuleMissing = true;
          }
        } catch (_) {}

        detail = directoryRuleMissing
            ? 'Deployed Firestore rules on project intellicareer-8fc5f do not include /staff_advisor_directory/{uid} yet. Publish the updated firestore.rules in Firebase Console -> Firestore Database -> Rules, then retry.'
            : 'Permission denied updating users/${targetUser.uid} or staff_advisor_directory/${targetUser.uid}. Verify ${approver.email} (${approver.uid}) has role="placement_coordinator" and accountStatus="approved" in Firestore and updated firestore.rules are published.';
      } else {
        detail = switch (e.code) {
          'unauthenticated' =>
            'Your authentication session expired. Please sign out and sign in again.',
          'not-found' =>
            'The target registration document was not found in Firestore.',
          _ =>
            e.message ?? 'Firestore error (${e.code}) updating approval status.',
        };
      }
      return AuthActionResult(success: false, message: detail);
    } on AuthServiceException catch (e) {
      return AuthActionResult(success: false, message: e.message);
    } catch (e) {
      return AuthActionResult(
        success: false,
        message: 'Unable to update registration approval status: $e',
      );
    }
  }

  /// Centralized role-based approval guard shared with tests and UI.
  static String? validateApprovalPermission({
    required UserProfile approver,
    required UserProfile targetUser,
  }) {
    if (approver.accountStatus != AccountStatus.approved) {
      return 'Only approved accounts can review registrations.';
    }
    if (approver.uid == targetUser.uid) {
      return 'A user cannot approve or reject their own registration.';
    }
    if (targetUser.accountStatus != AccountStatus.pending) {
      return 'Only pending registration requests can be reviewed.';
    }

    switch (targetUser.role) {
      case UserRole.student:
      case UserRole.studentCoordinator:
        if (approver.role != UserRole.staffAdvisor ||
            targetUser.assignedStaffAdvisorUid != approver.uid) {
          return 'Only the assigned Staff Advisor can approve or reject this ${targetUser.role.displayName} registration.';
        }
        return null;
      case UserRole.staffAdvisor:
        if (approver.role != UserRole.placementCoordinator) {
          return 'Only an approved Placement Coordinator can approve or reject Staff Advisor registrations.';
        }
        return null;
      case UserRole.placementCoordinator:
        if (approver.role != UserRole.administrator) {
          return 'Only an approved Administrator can approve Placement Coordinator accounts.';
        }
        return null;
      case UserRole.administrator:
        if (approver.role != UserRole.administrator) {
          return 'Only an approved Administrator can approve or reject Administrator registrations.';
        }
        return null;
    }
  }

  static String _pendingStatusMessageForRole(UserRole role) {
    switch (role) {
      case UserRole.student:
      case UserRole.studentCoordinator:
        return 'Your registration is awaiting Staff Advisor approval.';
      case UserRole.staffAdvisor:
        return 'Awaiting Placement Coordinator approval.';
      case UserRole.placementCoordinator:
      case UserRole.administrator:
        return 'Your ${role.displayName} registration is awaiting approval.';
    }
  }

  static String _rejectedStatusMessage(UserProfile profile) {
    final reasonPart = profile.rejectionReason != null &&
            profile.rejectionReason!.trim().isNotEmpty
        ? ' Reason: ${profile.rejectionReason}'
        : '';
    return 'Your registration has been rejected. Please contact the appropriate administrator.$reasonPart';
  }

  @override
  Future<void> signOut() async {
    if (isFirebaseReady) {
      await _auth.signOut();
    }
  }

  String _mapFirebaseAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
        return 'An account with this email address already exists. Please log in instead.';
      case 'invalid-email':
        return 'The email address format is invalid.';
      case 'user-not-found':
        return 'Account not found. Please check your email address or create a new account.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password. Please try again.';
      case 'user-disabled':
        return 'Your account is currently disabled. Please contact the administrator.';
      case 'weak-password':
        return 'Password does not satisfy security strength requirements.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'network-request-failed':
        return 'Unable to connect to the server. Please check your internet connection and try again.';
      default:
        return e.message ?? 'Authentication error (${e.code}).';
    }
  }
}
