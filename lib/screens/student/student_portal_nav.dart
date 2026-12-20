import 'package:material_ui/material_ui.dart';

/// All navigation destinations inside the IntelliCareer Student Portal.
///
/// Exact order:
/// 1. Dashboard
/// 2. My Profile
/// 3. Training & Development (Aptitude & Reasoning, Coding & Technical, English Communication)
/// 4. Company Preparation
/// 5. Quiz & Assessment (with integrated AI Question Practice)
/// 6. Resume Builder
/// 7. Mock Interview (with integrated audio & speech analysis)
/// 8. Skill Progress
/// 9. Job Recommendations
/// 10. Notifications
/// 11. Settings
/// (Logout is rendered as the sidebar footer action.)
enum StudentPortalPage {
  dashboard(
    title: 'Dashboard',
    navLabel: 'Dashboard',
    icon: Icons.dashboard_rounded,
  ),
  profile(
    title: 'My Profile',
    navLabel: 'My Profile',
    icon: Icons.person_outline_rounded,
  ),
  trainingAndDevelopment(
    title: 'Training & Development',
    navLabel: 'Training & Development',
    icon: Icons.school_outlined,
  ),
  companyPrep(
    title: 'Company Preparation',
    navLabel: 'Company Preparation',
    icon: Icons.business_center_outlined,
  ),
  quizAndAssessment(
    title: 'Quiz & Assessment',
    navLabel: 'Quiz & Assessment',
    icon: Icons.quiz_outlined,
  ),
  resumeBuilder(
    title: 'Resume Builder',
    navLabel: 'Resume Builder',
    icon: Icons.description_outlined,
  ),
  mockInterview(
    title: 'Mock Interview',
    navLabel: 'Mock Interview',
    icon: Icons.mic_none_rounded,
  ),
  skillProgress(
    title: 'Skill Progress',
    navLabel: 'Skill Progress',
    icon: Icons.insights_rounded,
  ),
  jobRecommendations(
    title: 'Job Recommendations',
    navLabel: 'Job Recommendations',
    icon: Icons.work_outline_rounded,
  ),
  notifications(
    title: 'Notifications',
    navLabel: 'Notifications',
    icon: Icons.notifications_none_rounded,
  ),
  settings(
    title: 'Settings',
    navLabel: 'Settings',
    icon: Icons.settings_outlined,
  );

  const StudentPortalPage({
    required this.title,
    required this.navLabel,
    required this.icon,
  });

  final String title;
  final String navLabel;
  final IconData icon;
}
