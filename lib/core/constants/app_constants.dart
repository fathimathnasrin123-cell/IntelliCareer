import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;

/// Centralized constants for IntelliCareer authentication and academic fields.
class AppConstants {
  AppConstants._();

  static const String appName = 'IntelliCareer';
  static const String projectSubtitle =
      'An AI-Driven Placement and Career Guidance System';
  static const String logoAssetPath =
      'assets/branding/intellicareer_logo_mark.png';
  static const String fullLogoAssetPath =
      'assets/branding/intellicareer_logo_full.png';
  static const String phoneCountryCode = '+91';

  /// Override via `--dart-define=BACKEND_BASE_URL=https://...`
  static const String backendBaseUrl = String.fromEnvironment(
    'BACKEND_BASE_URL',
    defaultValue: '',
  );

  /// Platform-aware backend base URL (Web/Desktop: localhost:8000, Android emulator: 10.0.2.2:8000).
  static String get resolvedBackendBaseUrl {
    final configured = backendBaseUrl.trim();
    if (configured.isNotEmpty) {
      return configured.endsWith('/')
          ? configured.substring(0, configured.length - 1)
          : configured;
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000';
    }
    return 'http://localhost:8000';
  }

  /// Exact six approved engineering departments.
  static const List<String> departments = [
    'Information Technology',
    'Computer Science',
    'Electrical and Electronics',
    'Electrical and Communication',
    'Mechanical',
    'Robotics & Artificial Intelligence',
  ];

  /// Four-year academic batch ranges; future batches are generated cleanly.
  static List<String> getBatchYearRanges({
    int startYear = 2022,
    int totalBatches = 7,
  }) {
    return List<String>.generate(totalBatches, (index) {
      final begin = startYear + index;
      final end = begin + 4;
      return '$begin–$end';
    });
  }

  static final List<String> defaultBatchYearRanges = getBatchYearRanges(
    startYear: 2022,
    totalBatches: 6,
  );

  /// Semester 1 to Semester 8.
  static const List<int> semesters = [1, 2, 3, 4, 5, 6, 7, 8];

  /// Department-to-class prefix mapping for Staff Advisor class assignments.
  static const Map<String, String> departmentClassPrefixes = {
    'Information Technology': 'IT',
    'Computer Science': 'CSE',
    'Electrical and Electronics': 'EEE',
    'Electrical and Communication': 'ECE',
    'Mechanical': 'ME',
    'Robotics & Artificial Intelligence': 'RAI',
  };

  /// Returns the assigned class string for [department] and [semester], or null if invalid.
  static String? getAssignedClassFor(String? department, int? semester) {
    if (department == null || semester == null) return null;
    final prefix = departmentClassPrefixes[department];
    if (prefix == null || !semesters.contains(semester)) return null;
    return '$prefix – Semester $semester';
  }

  /// Returns the 8 semester class options for the given [department].
  static List<String> getAssignedClassesForDepartment(String? department) {
    if (department == null) return const [];
    final prefix = departmentClassPrefixes[department];
    if (prefix == null) return const [];
    return List<String>.unmodifiable(
      semesters.map((sem) => '$prefix – Semester $sem'),
    );
  }

  /// Standard class assignments for Staff Advisors across all departments.
  static final List<String> assignedClasses = List<String>.unmodifiable(
    departments.expand(getAssignedClassesForDepartment),
  );

  static const String usersCollection = 'users';
  static const String staffAdvisorsCollection = 'staff_advisor_directory';
}
