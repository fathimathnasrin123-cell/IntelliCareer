import 'user_profile.dart';

/// Project item stored inside `student_profiles/{uid}.projects`.
class StudentProject {
  const StudentProject({
    required this.id,
    required this.title,
    required this.description,
    this.technologies = const [],
    this.projectType = 'Academic',
    this.link = '',
  });

  final String id;
  final String title;
  final String description;
  final List<String> technologies;
  final String projectType; // 'Academic' | 'Personal'
  final String link;

  factory StudentProject.fromMap(Map<String, dynamic> map) {
    return StudentProject(
      id: (map['id'] as String?) ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      title: (map['title'] as String?) ?? '',
      description: (map['description'] as String?) ?? '',
      technologies: (map['technologies'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .where((e) => e.trim().isNotEmpty)
              .toList() ??
          const [],
      projectType: (map['project_type'] as String?) ??
          (map['projectType'] as String?) ??
          'Academic',
      link: (map['link'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title.trim(),
      'description': description.trim(),
      'technologies': technologies,
      'project_type': projectType,
      'link': link.trim(),
    };
  }

  StudentProject copyWith({
    String? title,
    String? description,
    List<String>? technologies,
    String? projectType,
    String? link,
  }) {
    return StudentProject(
      id: id,
      title: title ?? this.title,
      description: description ?? this.description,
      technologies: technologies ?? this.technologies,
      projectType: projectType ?? this.projectType,
      link: link ?? this.link,
    );
  }
}

/// Optional internship or work experience stored in `student_profiles/{uid}.experience`.
class StudentExperience {
  const StudentExperience({
    required this.id,
    required this.experienceType,
    required this.organization,
    required this.role,
    required this.duration,
    this.description = '',
  });

  final String id;
  final String experienceType; // 'Internship' | 'Work Experience'
  final String organization;
  final String role;
  final String duration;
  final String description;

  factory StudentExperience.fromMap(Map<String, dynamic> map) {
    return StudentExperience(
      id: (map['id'] as String?) ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      experienceType: (map['experience_type'] as String?) ??
          (map['experienceType'] as String?) ??
          'Internship',
      organization: (map['organization'] as String?) ?? '',
      role: (map['role'] as String?) ?? '',
      duration: (map['duration'] as String?) ?? '',
      description: (map['description'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'experience_type': experienceType,
      'organization': organization.trim(),
      'role': role.trim(),
      'duration': duration.trim(),
      'description': description.trim(),
    };
  }
}

/// SDD-aligned Student Profile stored under `student_profiles/{uid}`.
///
/// SDD attributes:
/// - `profile_id`
/// - `user_id`
/// - `department`
/// - `academic_year`
/// - `cgpa`
/// - `skills` (array)
/// - `interests` (array)
/// - `career_preferences` (array)
/// - `education_details` (map)
/// - `updated_at`
///
/// SRS extensions:
/// - `projects` (array of maps)
/// - `experience` (array of maps)
class StudentProfile {
  const StudentProfile({
    required this.profileId,
    required this.userId,
    this.fullName = '',
    this.email = '',
    this.phoneNumber = '',
    this.dateOfBirth = '',
    this.photoUrl,
    this.department = '',
    this.academicYear = '',
    this.currentSemester,
    this.cgpa,
    this.skills = const [],
    this.interests = const [],
    this.careerPreferences = const [],
    this.projects = const [],
    this.experiences = const [],
    this.educationDetails = const {},
    this.updatedAt,
  });

  final String profileId;
  final String userId;
  final String fullName;
  final String email;
  final String phoneNumber;
  final String dateOfBirth;
  final String? photoUrl;
  final String department;
  final String academicYear;
  final int? currentSemester;
  final double? cgpa;
  final List<String> skills;
  final List<String> interests;
  final List<String> careerPreferences;
  final List<StudentProject> projects;
  final List<StudentExperience> experiences;
  final Map<String, dynamic> educationDetails;
  final DateTime? updatedAt;

  /// Creates an initial [StudentProfile] seeded from an authenticated [UserProfile].
  factory StudentProfile.fromUserProfile(UserProfile user) {
    return StudentProfile(
      profileId: user.uid,
      userId: user.uid,
      fullName: user.name,
      email: user.email,
      phoneNumber: user.phoneNumber ?? '',
      dateOfBirth: user.dateOfBirth ?? '',
      department: user.department ?? '',
      academicYear: user.batch ?? '',
      currentSemester: user.currentSemester,
      cgpa: user.cgpa,
      skills: List<String>.from(user.skills),
      interests: List<String>.from(user.interests),
      careerPreferences: const [],
      projects: const [],
      experiences: const [],
      educationDetails: {
        'department': user.department ?? '',
        'batch': user.batch ?? '',
        'current_semester': user.currentSemester,
        'cgpa': user.cgpa,
      },
      updatedAt: user.updatedAt,
    );
  }

  factory StudentProfile.fromFirestore(
    Map<String, dynamic> map, {
    required UserProfile fallbackUser,
  }) {
    final rawSkills = (map['skills'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .where((e) => e.trim().isNotEmpty)
            .toList() ??
        fallbackUser.skills;
    final rawInterests = (map['interests'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .where((e) => e.trim().isNotEmpty)
            .toList() ??
        fallbackUser.interests;
    final rawPrefs = (map['career_preferences'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .where((e) => e.trim().isNotEmpty)
            .toList() ??
        const <String>[];
    final rawProjects = (map['projects'] as List<dynamic>?)
            ?.whereType<Map<String, dynamic>>()
            .map(StudentProject.fromMap)
            .toList() ??
        const <StudentProject>[];
    final rawExp = (map['experience'] as List<dynamic>?)
            ?.whereType<Map<String, dynamic>>()
            .map(StudentExperience.fromMap)
            .toList() ??
        const <StudentExperience>[];
    final eduMap = map['education_details'] is Map<String, dynamic>
        ? Map<String, dynamic>.from(
            map['education_details'] as Map<String, dynamic>,
          )
        : <String, dynamic>{};

    return StudentProfile(
      profileId: (map['profile_id'] as String?) ?? fallbackUser.uid,
      userId: (map['user_id'] as String?) ?? fallbackUser.uid,
      fullName: (map['full_name'] as String?) ?? fallbackUser.name,
      email: fallbackUser.email,
      phoneNumber:
          (map['phone_number'] as String?) ?? fallbackUser.phoneNumber ?? '',
      dateOfBirth:
          (map['date_of_birth'] as String?) ?? fallbackUser.dateOfBirth ?? '',
      photoUrl: map['photo_url'] as String?,
      department:
          (map['department'] as String?) ?? fallbackUser.department ?? '',
      academicYear:
          (map['academic_year'] as String?) ?? fallbackUser.batch ?? '',
      currentSemester: (eduMap['current_semester'] as num?)?.toInt() ??
          (map['current_semester'] as num?)?.toInt() ??
          fallbackUser.currentSemester,
      cgpa: (map['cgpa'] as num?)?.toDouble() ?? fallbackUser.cgpa,
      skills: rawSkills,
      interests: rawInterests,
      careerPreferences: rawPrefs,
      projects: rawProjects,
      experiences: rawExp,
      educationDetails: eduMap,
      updatedAt: _parseDate(map['updated_at']),
    );
  }

  Map<String, dynamic> toFirestoreMap() {
    return {
      'profile_id': profileId,
      'user_id': userId,
      'full_name': fullName.trim(),
      'phone_number': phoneNumber.trim(),
      'date_of_birth': dateOfBirth.trim(),
      'photo_url': photoUrl,
      'department': department.trim(),
      'academic_year': academicYear.trim(),
      'current_semester': currentSemester,
      'cgpa': cgpa,
      'skills': skills,
      'interests': interests,
      'career_preferences': careerPreferences,
      'projects': projects.map((e) => e.toMap()).toList(),
      'experience': experiences.map((e) => e.toMap()).toList(),
      'education_details': {
        ...educationDetails,
        'department': department.trim(),
        'batch': academicYear.trim(),
        'current_semester': currentSemester,
        'cgpa': cgpa,
      },
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
  }

  StudentProfile copyWith({
    String? fullName,
    String? phoneNumber,
    String? dateOfBirth,
    String? photoUrl,
    String? department,
    String? academicYear,
    int? currentSemester,
    double? cgpa,
    List<String>? skills,
    List<String>? interests,
    List<String>? careerPreferences,
    List<StudentProject>? projects,
    List<StudentExperience>? experiences,
    Map<String, dynamic>? educationDetails,
    DateTime? updatedAt,
  }) {
    return StudentProfile(
      profileId: profileId,
      userId: userId,
      fullName: fullName ?? this.fullName,
      email: email,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      photoUrl: photoUrl ?? this.photoUrl,
      department: department ?? this.department,
      academicYear: academicYear ?? this.academicYear,
      currentSemester: currentSemester ?? this.currentSemester,
      cgpa: cgpa ?? this.cgpa,
      skills: skills ?? this.skills,
      interests: interests ?? this.interests,
      careerPreferences: careerPreferences ?? this.careerPreferences,
      projects: projects ?? this.projects,
      experiences: experiences ?? this.experiences,
      educationDetails: educationDetails ?? this.educationDetails,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Calculates actual profile completion percentage (0..100) from real fields.
  /// Registration alone will NOT yield 100%.
  int get completionPercentage {
    int completed = 0;
    const total = 10;

    if (fullName.trim().isNotEmpty) completed++;
    if (phoneNumber.trim().isNotEmpty) completed++;
    if (dateOfBirth.trim().isNotEmpty) completed++;
    if (department.trim().isNotEmpty) completed++;
    if (academicYear.trim().isNotEmpty && currentSemester != null) completed++;
    if (cgpa != null && cgpa! > 0) completed++;
    if (skills.isNotEmpty) completed++;
    if (interests.isNotEmpty) completed++;
    if (projects.isNotEmpty) completed++;
    if (careerPreferences.isNotEmpty) completed++;

    return ((completed / total) * 100).round();
  }

  /// Lists incomplete sections so the UI can guide the student.
  List<String> get incompleteSections {
    final missing = <String>[];
    if (phoneNumber.trim().isEmpty || dateOfBirth.trim().isEmpty) {
      missing.add('Personal Information');
    }
    if (department.trim().isEmpty ||
        academicYear.trim().isEmpty ||
        currentSemester == null ||
        cgpa == null) {
      missing.add('Academic Information');
    }
    if (skills.isEmpty) missing.add('Technical Skills');
    if (interests.isEmpty) missing.add('Interests');
    if (projects.isEmpty) missing.add('Projects');
    if (careerPreferences.isEmpty) missing.add('Career Preferences');
    return missing;
  }

  static DateTime? _parseDate(dynamic raw) {
    if (raw is String) return DateTime.tryParse(raw);
    if (raw != null && raw.toString().contains('Timestamp')) {
      try {
        return (raw as dynamic).toDate() as DateTime?;
      } catch (_) {
        return null;
      }
    }
    return null;
  }
}
