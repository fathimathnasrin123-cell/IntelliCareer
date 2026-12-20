import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../models/student_profile.dart';
import '../../../models/user_profile.dart';
import '../widgets/student_portal_widgets.dart';

/// Complete My Profile page supporting view & edit modes with Cloud Firestore persistence.
class StudentProfilePage extends StatefulWidget {
  const StudentProfilePage({
    super.key,
    required this.user,
    required this.profile,
    required this.staffAdvisorName,
    required this.onSave,
    this.initialEditMode = false,
  });

  final UserProfile user;
  final StudentProfile profile;
  final String? staffAdvisorName;
  final Future<void> Function(StudentProfile updated) onSave;
  final bool initialEditMode;

  @override
  State<StudentProfilePage> createState() => _StudentProfilePageState();
}

class _StudentProfilePageState extends State<StudentProfilePage> {
  static const List<String> _suggestedSkills = [
    'Java',
    'Python',
    'Dart',
    'Flutter',
    'HTML',
    'CSS',
    'JavaScript',
    'SQL',
    'Machine Learning',
    'Artificial Intelligence',
    'Data Structures',
  ];

  static const List<String> _suggestedInterests = [
    'Artificial Intelligence',
    'Web Development',
    'Mobile Application Development',
    'Cloud Computing',
    'Cybersecurity',
    'Data Science',
    'Software Engineering',
  ];

  static const List<String> _careerRoleOptions = [
    'Software Developer',
    'Data Analyst',
    'AI/ML Engineer',
    'Web Developer',
    'Cloud Engineer',
    'Cybersecurity Analyst',
    'Mobile Application Developer',
  ];

  bool _isEditing = false;
  bool _isSaving = false;
  String? _statusMessage;
  bool _statusIsError = false;

  late TextEditingController _nameCtrl;
  late TextEditingController _phoneCtrl;
  late TextEditingController _dobCtrl;
  late TextEditingController _batchCtrl;
  late TextEditingController _semCtrl;
  late TextEditingController _cgpaCtrl;
  late TextEditingController _skillInputCtrl;
  late TextEditingController _interestInputCtrl;

  late List<String> _skills;
  late List<String> _interests;
  late List<String> _careerPrefs;
  late List<StudentProject> _projects;
  late List<StudentExperience> _experiences;

  @override
  void initState() {
    super.initState();
    _isEditing = widget.initialEditMode;
    _initFromProfile(widget.profile);
  }

  @override
  void didUpdateWidget(covariant StudentProfilePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialEditMode && !oldWidget.initialEditMode) {
      _isEditing = true;
    }
    if (!_isEditing && oldWidget.profile != widget.profile) {
      _syncControllers(widget.profile);
    }
  }

  void _syncControllers(StudentProfile p) {
    _nameCtrl.text = p.fullName;
    _phoneCtrl.text = p.phoneNumber;
    _dobCtrl.text = p.dateOfBirth;
    _batchCtrl.text = p.academicYear;
    _semCtrl.text = p.currentSemester?.toString() ?? '';
    _cgpaCtrl.text = p.cgpa?.toString() ?? '';
    _skillInputCtrl.clear();
    _interestInputCtrl.clear();
    _skills = List<String>.from(p.skills);
    _interests = List<String>.from(p.interests);
    _careerPrefs = List<String>.from(p.careerPreferences);
    _projects = List<StudentProject>.from(p.projects);
    _experiences = List<StudentExperience>.from(p.experiences);
  }

  void _initFromProfile(StudentProfile p) {
    _nameCtrl = TextEditingController(text: p.fullName);
    _phoneCtrl = TextEditingController(text: p.phoneNumber);
    _dobCtrl = TextEditingController(text: p.dateOfBirth);
    _batchCtrl = TextEditingController(text: p.academicYear);
    _semCtrl =
        TextEditingController(text: p.currentSemester?.toString() ?? '');
    _cgpaCtrl = TextEditingController(text: p.cgpa?.toString() ?? '');
    _skillInputCtrl = TextEditingController();
    _interestInputCtrl = TextEditingController();
    _skills = List<String>.from(p.skills);
    _interests = List<String>.from(p.interests);
    _careerPrefs = List<String>.from(p.careerPreferences);
    _projects = List<StudentProject>.from(p.projects);
    _experiences = List<StudentExperience>.from(p.experiences);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _dobCtrl.dispose();
    _batchCtrl.dispose();
    _semCtrl.dispose();
    _cgpaCtrl.dispose();
    _skillInputCtrl.dispose();
    _interestInputCtrl.dispose();
    super.dispose();
  }

  void _cancelEditing() {
    setState(() {
      _isEditing = false;
      _statusMessage = null;
      _syncControllers(widget.profile);
    });
  }

  Future<void> _saveChanges() async {
    final name = _nameCtrl.text.trim();
    if (name.length < 2) {
      setState(() {
        _statusMessage = 'Full name must be at least 2 characters.';
        _statusIsError = true;
      });
      return;
    }

    final semText = _semCtrl.text.trim();
    int? semester;
    if (semText.isNotEmpty) {
      semester = int.tryParse(semText);
      if (semester == null || semester < 1 || semester > 8) {
        setState(() {
          _statusMessage = 'Current semester must be between 1 and 8.';
          _statusIsError = true;
        });
        return;
      }
    }

    final cgpaText = _cgpaCtrl.text.trim();
    double? cgpa;
    if (cgpaText.isNotEmpty) {
      cgpa = double.tryParse(cgpaText);
      if (cgpa == null || cgpa < 0 || cgpa > 10) {
        setState(() {
          _statusMessage = 'CGPA must be a number between 0 and 10.';
          _statusIsError = true;
        });
        return;
      }
    }

    setState(() {
      _isSaving = true;
      _statusMessage = null;
    });

    final updated = widget.profile.copyWith(
      fullName: name,
      phoneNumber: _phoneCtrl.text.trim(),
      dateOfBirth: _dobCtrl.text.trim(),
      academicYear: _batchCtrl.text.trim(),
      currentSemester: semester,
      cgpa: cgpa,
      skills: _skills,
      interests: _interests,
      careerPreferences: _careerPrefs,
      projects: _projects,
      experiences: _experiences,
      updatedAt: DateTime.now().toUtc(),
    );

    try {
      await widget.onSave(updated);
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _isEditing = false;
        _statusMessage = 'Profile changes saved successfully to Firestore.';
        _statusIsError = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _statusMessage = 'Could not save profile changes. Please try again.';
        _statusIsError = true;
      });
    }
  }

  void _addSkill([String? preset]) {
    final value = (preset ?? _skillInputCtrl.text).trim();
    if (value.isEmpty) return;
    if (!_skills.any((s) => s.toLowerCase() == value.toLowerCase())) {
      setState(() {
        _skills.add(value);
        if (preset == null) _skillInputCtrl.clear();
      });
    }
  }

  void _addInterest([String? preset]) {
    final value = (preset ?? _interestInputCtrl.text).trim();
    if (value.isEmpty) return;
    if (!_interests.any((s) => s.toLowerCase() == value.toLowerCase())) {
      setState(() {
        _interests.add(value);
        if (preset == null) _interestInputCtrl.clear();
      });
    }
  }

  Future<void> _showProjectDialog({StudentProject? existing, int? index}) async {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    final techCtrl = TextEditingController(
      text: existing?.technologies.join(', ') ?? '',
    );
    final linkCtrl = TextEditingController(text: existing?.link ?? '');
    String projectType = existing?.projectType ?? 'Academic';

    final saved = await showDialog<StudentProject>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(existing == null ? 'Add Project' : 'Edit Project'),
              content: SizedBox(
                width: 460,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        controller: titleCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Project Title *',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: descCtrl,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Project Description *',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: techCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Technologies Used (comma-separated)',
                          hintText: 'Flutter, Firebase, Python',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: projectType,
                        decoration: const InputDecoration(
                          labelText: 'Project Type',
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'Academic',
                            child: Text('Academic'),
                          ),
                          DropdownMenuItem(
                            value: 'Personal',
                            child: Text('Personal'),
                          ),
                        ],
                        onChanged: (v) {
                          if (v != null) {
                            setDialogState(() => projectType = v);
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: linkCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Project Link (optional)',
                          hintText: 'https://github.com/...',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () {
                    final title = titleCtrl.text.trim();
                    final desc = descCtrl.text.trim();
                    if (title.isEmpty || desc.isEmpty) return;
                    final techs = techCtrl.text
                        .split(',')
                        .map((e) => e.trim())
                        .where((e) => e.isNotEmpty)
                        .toList();
                    Navigator.of(context).pop(
                      StudentProject(
                        id: existing?.id ??
                            DateTime.now().microsecondsSinceEpoch.toString(),
                        title: title,
                        description: desc,
                        technologies: techs,
                        projectType: projectType,
                        link: linkCtrl.text.trim(),
                      ),
                    );
                  },
                  child: const Text('Save Project'),
                ),
              ],
            );
          },
        );
      },
    );

    if (saved != null) {
      setState(() {
        if (index != null) {
          _projects[index] = saved;
        } else {
          _projects.add(saved);
        }
      });
    }
  }

  Future<void> _showExperienceDialog() async {
    final orgCtrl = TextEditingController();
    final roleCtrl = TextEditingController();
    final durationCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    String expType = 'Internship';

    final saved = await showDialog<StudentExperience>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Add Experience'),
              content: SizedBox(
                width: 460,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DropdownButtonFormField<String>(
                        initialValue: expType,
                        decoration: const InputDecoration(
                          labelText: 'Experience Type',
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'Internship',
                            child: Text('Internship'),
                          ),
                          DropdownMenuItem(
                            value: 'Work Experience',
                            child: Text('Work Experience'),
                          ),
                        ],
                        onChanged: (v) {
                          if (v != null) setDialogState(() => expType = v);
                        },
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: orgCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Organization Name *',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: roleCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Role / Designation *',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: durationCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Duration *',
                          hintText: 'e.g. Jun 2025 - Aug 2025',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: descCtrl,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Description',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () {
                    if (orgCtrl.text.trim().isEmpty ||
                        roleCtrl.text.trim().isEmpty) {
                      return;
                    }
                    Navigator.of(context).pop(
                      StudentExperience(
                        id: DateTime.now().microsecondsSinceEpoch.toString(),
                        experienceType: expType,
                        organization: orgCtrl.text.trim(),
                        role: roleCtrl.text.trim(),
                        duration: durationCtrl.text.trim(),
                        description: descCtrl.text.trim(),
                      ),
                    );
                  },
                  child: const Text('Save Experience'),
                ),
              ],
            );
          },
        );
      },
    );

    if (saved != null) {
      setState(() => _experiences.add(saved));
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = widget.profile;
    final completion = profile.completionPercentage;
    final missing = profile.incompleteSections;
    final initials = (profile.fullName.trim().isNotEmpty
            ? profile.fullName.trim().split(' ').map((e) => e[0]).take(2).join()
            : 'S')
        .toUpperCase();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Card
          PortalCard(
            child: Wrap(
              spacing: 18,
              runSpacing: 16,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircleAvatar(
                      radius: 32,
                      backgroundColor: AppColors.darkNavyBlue,
                      child: Text(
                        initials,
                        style: const TextStyle(
                          color: AppColors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          profile.fullName.isNotEmpty
                              ? profile.fullName
                              : 'Student Profile',
                          style: const TextStyle(
                            color: AppColors.darkNavyBlue,
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          profile.email,
                          style: const TextStyle(
                            color: AppColors.greyBlue,
                            fontSize: 13.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${profile.department.isNotEmpty ? profile.department : "Department not set"} • ${widget.user.role.displayName}',
                          style: const TextStyle(
                            color: AppColors.brightCyanBlue,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                if (!_isEditing)
                  ElevatedButton.icon(
                    key: const Key('edit_profile_button'),
                    onPressed: () {
                      setState(() {
                        _isEditing = true;
                        _statusMessage = null;
                      });
                    },
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Edit Profile'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.darkNavyBlue,
                      foregroundColor: AppColors.white,
                    ),
                  )
                else
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      OutlinedButton(
                        onPressed: _isSaving ? null : _cancelEditing,
                        child: const Text('Cancel'),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton.icon(
                        key: const Key('save_profile_button'),
                        onPressed: _isSaving ? null : _saveChanges,
                        icon: _isSaving
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.white,
                                ),
                              )
                            : const Icon(Icons.save_outlined, size: 18),
                        label: Text(_isSaving ? 'Saving...' : 'Save Changes'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.brightCyanBlue,
                          foregroundColor: AppColors.white,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),

          if (_statusMessage != null) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: (_statusIsError
                        ? AppColors.errorRed
                        : AppColors.successGreen)
                    .withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: _statusIsError
                      ? AppColors.errorRed
                      : AppColors.successGreen,
                ),
              ),
              child: Text(
                _statusMessage!,
                style: TextStyle(
                  color: _statusIsError
                      ? AppColors.errorRed
                      : AppColors.successGreen,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
          ],

          const SizedBox(height: 18),

          // H. Profile Completion
          PortalCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PortalProgressRow(
                  label: 'Profile Completion',
                  value: completion / 100.0,
                  statusText: '$completion% Complete',
                  color: completion >= 80
                      ? AppColors.successGreen
                      : AppColors.brightCyanBlue,
                ),
                if (missing.isNotEmpty)
                  Text(
                    'Incomplete sections: ${missing.join(', ')}',
                    style: const TextStyle(
                      color: AppColors.greyBlue,
                      fontSize: 12.5,
                    ),
                  )
                else
                  const Text(
                    'All required profile sections are complete!',
                    style: TextStyle(
                      color: AppColors.successGreen,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // A. Personal Information
          PortalCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const PortalSectionHeader(title: 'Personal Information'),
                const SizedBox(height: 16),
                _buildFieldsGrid([
                  _EditableField(
                    label: 'Full Name',
                    value: profile.fullName,
                    controller: _nameCtrl,
                    isEditing: _isEditing,
                  ),
                  _ReadOnlyField(
                    label: 'Email Address (Verified Auth)',
                    value: profile.email,
                  ),
                  _EditableField(
                    label: 'Phone Number',
                    value: profile.phoneNumber,
                    controller: _phoneCtrl,
                    isEditing: _isEditing,
                  ),
                  _EditableField(
                    label: 'Date of Birth',
                    value: profile.dateOfBirth,
                    controller: _dobCtrl,
                    isEditing: _isEditing,
                    hint: 'YYYY-MM-DD',
                  ),
                ]),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // B. Academic Information
          PortalCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const PortalSectionHeader(
                  title: 'Academic Information',
                  subtitle:
                      'Role, account status, and assigned Staff Advisor are managed by the authorized approval workflow.',
                ),
                const SizedBox(height: 16),
                _buildFieldsGrid([
                  _ReadOnlyField(
                    label: 'Department',
                    value: profile.department.isNotEmpty
                        ? profile.department
                        : 'Not set',
                  ),
                  _EditableField(
                    label: 'Batch / Academic Year',
                    value: profile.academicYear,
                    controller: _batchCtrl,
                    isEditing: _isEditing,
                    hint: 'e.g. 2022-2026',
                  ),
                  _EditableField(
                    label: 'Current Semester',
                    value: profile.currentSemester?.toString() ?? '',
                    controller: _semCtrl,
                    isEditing: _isEditing,
                    hint: '1 - 8',
                  ),
                  _EditableField(
                    label: 'CGPA',
                    value: profile.cgpa?.toString() ?? '',
                    controller: _cgpaCtrl,
                    isEditing: _isEditing,
                    hint: '0.0 - 10.0',
                  ),
                  _ReadOnlyField(
                    label: 'Assigned Staff Advisor',
                    value: widget.staffAdvisorName ??
                        (widget.user.assignedStaffAdvisorUid != null
                            ? 'Assigned (pending directory lookup)'
                            : 'Not assigned'),
                  ),
                  _ReadOnlyField(
                    label: 'Approval Status',
                    value: widget.user.accountStatus.displayLabel,
                  ),
                ]),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // C. Technical Skills
          PortalCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const PortalSectionHeader(
                  title: 'Technical Skills',
                  subtitle: 'Add programming languages, frameworks, and tools.',
                ),
                const SizedBox(height: 14),
                if (_skills.isEmpty)
                  const Text(
                    'No technical skills added yet.',
                    style: TextStyle(color: AppColors.greyBlue, fontSize: 13),
                  )
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _skills
                        .map(
                          (skill) => Chip(
                            label: Text(skill),
                            backgroundColor: AppColors.lightBlue,
                            labelStyle: const TextStyle(
                              color: AppColors.darkNavyBlue,
                              fontWeight: FontWeight.w600,
                              fontSize: 12.5,
                            ),
                            onDeleted: _isEditing
                                ? () => setState(() => _skills.remove(skill))
                                : null,
                          ),
                        )
                        .toList(),
                  ),
                if (_isEditing) ...[
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _skillInputCtrl,
                          onSubmitted: (_) => _addSkill(),
                          decoration: const InputDecoration(
                            hintText: 'Add a skill (e.g. Flutter, Python)',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton(
                        onPressed: _addSkill,
                        child: const Text('Add'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: _suggestedSkills
                        .where((s) => !_skills.contains(s))
                        .map(
                          (s) => ActionChip(
                            label: Text('+ $s'),
                            onPressed: () => _addSkill(s),
                          ),
                        )
                        .toList(),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),

          // D. Interests
          PortalCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const PortalSectionHeader(
                  title: 'Interests',
                  subtitle: 'Domains and areas you are passionate about.',
                ),
                const SizedBox(height: 14),
                if (_interests.isEmpty)
                  const Text(
                    'No interests added yet.',
                    style: TextStyle(color: AppColors.greyBlue, fontSize: 13),
                  )
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _interests
                        .map(
                          (item) => Chip(
                            label: Text(item),
                            backgroundColor: AppColors.offWhite,
                            side: const BorderSide(color: AppColors.softBlue),
                            onDeleted: _isEditing
                                ? () => setState(() => _interests.remove(item))
                                : null,
                          ),
                        )
                        .toList(),
                  ),
                if (_isEditing) ...[
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _interestInputCtrl,
                          onSubmitted: (_) => _addInterest(),
                          decoration: const InputDecoration(
                            hintText: 'Add an interest',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton(
                        onPressed: _addInterest,
                        child: const Text('Add'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: _suggestedInterests
                        .where((s) => !_interests.contains(s))
                        .map(
                          (s) => ActionChip(
                            label: Text('+ $s'),
                            onPressed: () => _addInterest(s),
                          ),
                        )
                        .toList(),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),

          // E. Projects
          PortalCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PortalSectionHeader(
                  title: 'Projects',
                  subtitle: 'Showcase your academic and personal projects.',
                  trailing: _isEditing
                      ? OutlinedButton.icon(
                          onPressed: () => _showProjectDialog(),
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text('Add Project'),
                        )
                      : null,
                ),
                const SizedBox(height: 14),
                if (_projects.isEmpty)
                  const Text(
                    'No projects added yet.',
                    style: TextStyle(color: AppColors.greyBlue, fontSize: 13),
                  )
                else
                  Column(
                    children: List.generate(_projects.length, (i) {
                      final proj = _projects[i];
                      return Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.offWhite,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.softBlue),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${proj.title} (${proj.projectType})',
                                    style: const TextStyle(
                                      color: AppColors.darkNavyBlue,
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                if (_isEditing) ...[
                                  IconButton(
                                    icon: const Icon(
                                      Icons.edit_outlined,
                                      size: 18,
                                    ),
                                    onPressed: () => _showProjectDialog(
                                      existing: proj,
                                      index: i,
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      size: 18,
                                      color: AppColors.errorRed,
                                    ),
                                    onPressed: () => setState(
                                      () => _projects.removeAt(i),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              proj.description,
                              style: const TextStyle(
                                color: AppColors.greyBlue,
                                fontSize: 13,
                              ),
                            ),
                            if (proj.technologies.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: proj.technologies
                                    .map(
                                      (t) => Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.lightBlue,
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          t,
                                          style: const TextStyle(
                                            color: AppColors.darkNavyBlue,
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    )
                                    .toList(),
                              ),
                            ],
                          ],
                        ),
                      );
                    }),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // F. Career Preferences
          PortalCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const PortalSectionHeader(
                  title: 'Career Preferences',
                  subtitle: 'Select one or more target career roles.',
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _careerRoleOptions.map((role) {
                    final selected = _careerPrefs.contains(role);
                    return FilterChip(
                      label: Text(role),
                      selected: selected,
                      selectedColor: AppColors.brightCyanBlue.withValues(alpha: 0.18),
                      checkmarkColor: AppColors.darkNavyBlue,
                      onSelected: _isEditing
                          ? (val) {
                              setState(() {
                                if (val) {
                                  _careerPrefs.add(role);
                                } else {
                                  _careerPrefs.remove(role);
                                }
                              });
                            }
                          : null,
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFieldsGrid(List<Widget> children) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = constraints.maxWidth >= 640 ? 2 : 1;
        final itemWidth = (constraints.maxWidth - (cols - 1) * 16) / cols;
        return Wrap(
          spacing: 16,
          runSpacing: 14,
          children: children
              .map((w) => SizedBox(width: itemWidth, child: w))
              .toList(),
        );
      },
    );
  }
}

class _EditableField extends StatelessWidget {
  const _EditableField({
    required this.label,
    required this.value,
    required this.controller,
    required this.isEditing,
    this.hint,
  });

  final String label;
  final String value;
  final TextEditingController controller;
  final bool isEditing;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    if (!isEditing) {
      return _ReadOnlyField(
        label: label,
        value: value.trim().isNotEmpty ? value : 'Not provided',
      );
    }
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        border: const OutlineInputBorder(),
        isDense: true,
      ),
    );
  }
}

class _ReadOnlyField extends StatelessWidget {
  const _ReadOnlyField({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.greyBlue,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.offWhite,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.softBlue),
          ),
          child: Text(
            value,
            style: const TextStyle(
              color: AppColors.darkNavyBlue,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
