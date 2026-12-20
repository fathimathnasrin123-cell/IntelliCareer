import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../models/student_profile.dart';
import '../student_portal_nav.dart';
import '../widgets/student_portal_widgets.dart';

/// Home page for the IntelliCareer Student Portal.
///
/// Highlights the three core gamification statistics directly on the dashboard:
/// Total Points Earned, Badges Earned, and Activities Completed.
class StudentDashboardHomePage extends StatelessWidget {
  const StudentDashboardHomePage({
    super.key,
    required this.profile,
    required this.onNavigate,
    required this.onCompleteProfile,
  });

  final StudentProfile profile;
  final ValueChanged<StudentPortalPage> onNavigate;
  final VoidCallback onCompleteProfile;

  @override
  Widget build(BuildContext context) {
    final completion = profile.completionPercentage;
    final firstName = profile.fullName.trim().isNotEmpty
        ? profile.fullName.trim().split(' ').first
        : 'Student';
    final dept = profile.department.isNotEmpty
        ? profile.department
        : 'Department not set';
    final semText = profile.currentSemester != null
        ? 'Semester ${profile.currentSemester}'
        : 'Semester not set';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Welcome Banner
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.darkNavyBlue,
              borderRadius: BorderRadius.circular(16),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x1F20375D),
                  blurRadius: 16,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth > 680;
                final textColumn = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Welcome back, $firstName!',
                      style: const TextStyle(
                        color: AppColors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Stay consistent with daily practice. Every completed assessment and skill milestone brings you closer to your dream placement.',
                      style: TextStyle(
                        color: AppColors.white.withValues(alpha: 0.85),
                        fontSize: 13.5,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        _WelcomeChip(
                          icon: Icons.school_outlined,
                          label: dept,
                        ),
                        _WelcomeChip(
                          icon: Icons.calendar_today_outlined,
                          label: semText,
                        ),
                        if (profile.academicYear.isNotEmpty)
                          _WelcomeChip(
                            icon: Icons.groups_outlined,
                            label: 'Batch ${profile.academicYear}',
                          ),
                      ],
                    ),
                  ],
                );

                final completionBox = Container(
                  width: isWide ? 240 : double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.white.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.white.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Text(
                            'Profile Completion',
                            style: TextStyle(
                              color: AppColors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '$completion%',
                            style: const TextStyle(
                              color: AppColors.brightCyanBlue,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: completion / 100.0,
                          minHeight: 8,
                          backgroundColor:
                              AppColors.white.withValues(alpha: 0.2),
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            AppColors.brightCyanBlue,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: TextButton(
                          key: const Key('complete_profile_cta'),
                          onPressed: onCompleteProfile,
                          style: TextButton.styleFrom(
                            backgroundColor: AppColors.brightCyanBlue,
                            foregroundColor: AppColors.white,
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: Text(
                            completion < 100
                                ? 'Complete Profile'
                                : 'Edit Profile',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );

                if (isWide) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(child: textColumn),
                      const SizedBox(width: 24),
                      completionBox,
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    textColumn,
                    const SizedBox(height: 18),
                    completionBox,
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 24),

          // Integrated Gamification Statistics (3 required cards)
          const PortalSectionHeader(
            title: 'Your Progress & Rewards',
            subtitle:
                'Live statistics calculated from your completed activities and earned rewards.',
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 760;
              final cards = [
                const SummaryMetricCard(
                  title: 'Total Points Earned',
                  value: '0 pts',
                  subtitle: 'Complete activities to earn points',
                  icon: Icons.stars_rounded,
                  accentColor: AppColors.warningAmber,
                ),
                const SummaryMetricCard(
                  title: 'Badges Earned',
                  value: '0',
                  subtitle: 'No badges earned yet',
                  icon: Icons.emoji_events_outlined,
                  accentColor: AppColors.darkNavyBlue,
                ),
                SummaryMetricCard(
                  title: 'Activities Completed',
                  value: '0',
                  subtitle: 'Start Training & Development or Quiz & Assessment',
                  icon: Icons.task_alt_rounded,
                  accentColor: AppColors.successGreen,
                  onTap: () =>
                      onNavigate(StudentPortalPage.trainingAndDevelopment),
                ),
              ];

              if (isWide) {
                return IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: cards[0]),
                      const SizedBox(width: 16),
                      Expanded(child: cards[1]),
                      const SizedBox(width: 16),
                      Expanded(child: cards[2]),
                    ],
                  ),
                );
              }
              return Column(
                children: [
                  cards[0],
                  const SizedBox(height: 14),
                  cards[1],
                  const SizedBox(height: 14),
                  cards[2],
                ],
              );
            },
          ),
          const SizedBox(height: 24),

          // Learning Progress & Quick Access
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 900;
              final progressCard = PortalCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const PortalSectionHeader(
                      title: 'Training & Development Progress',
                      subtitle: 'Tracks your progress across core modules.',
                    ),
                    const SizedBox(height: 16),
                    const PortalProgressRow(
                      label: 'Aptitude & Reasoning',
                      value: 0,
                      statusText: 'Not started',
                      color: AppColors.brightCyanBlue,
                    ),
                    const PortalProgressRow(
                      label: 'Coding & Technical',
                      value: 0,
                      statusText: 'Not started',
                      color: AppColors.darkNavyBlue,
                    ),
                    const PortalProgressRow(
                      label: 'English Communication (Written)',
                      value: 0,
                      statusText: 'Not started',
                      color: AppColors.successGreen,
                    ),
                    const Divider(height: 24, color: AppColors.softBlue),
                    const Text(
                      'Assessment Performance',
                      style: TextStyle(
                        color: AppColors.darkNavyBlue,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'No assessments completed yet. Once you complete quizzes or practice tests, your score trends will appear here.',
                      style: TextStyle(
                        color: AppColors.greyBlue,
                        fontSize: 12.5,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              );

              final quickAccessCard = PortalCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const PortalSectionHeader(
                      title: 'Quick Actions',
                      subtitle: 'Jump directly into your placement preparation.',
                    ),
                    const SizedBox(height: 14),
                    _QuickActionTile(
                      icon: Icons.school_outlined,
                      title: 'Training & Development',
                      subtitle: 'Aptitude, Coding & Written English practice',
                      onTap: () =>
                          onNavigate(StudentPortalPage.trainingAndDevelopment),
                    ),
                    _QuickActionTile(
                      icon: Icons.business_center_outlined,
                      title: 'Company Preparation',
                      subtitle: 'TCS, Wipro, Infosys, Accenture & more',
                      onTap: () => onNavigate(StudentPortalPage.companyPrep),
                    ),
                    _QuickActionTile(
                      icon: Icons.quiz_outlined,
                      title: 'Quiz & Assessment',
                      subtitle: 'Topic quizzes with integrated AI practice',
                      onTap: () =>
                          onNavigate(StudentPortalPage.quizAndAssessment),
                    ),
                    _QuickActionTile(
                      icon: Icons.mic_none_rounded,
                      title: 'Mock Interview',
                      subtitle: 'Audio recording & speech delivery feedback',
                      onTap: () => onNavigate(StudentPortalPage.mockInterview),
                    ),
                  ],
                ),
              );

              if (isWide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 5, child: progressCard),
                    const SizedBox(width: 16),
                    Expanded(flex: 5, child: quickAccessCard),
                  ],
                );
              }
              return Column(
                children: [
                  progressCard,
                  const SizedBox(height: 16),
                  quickAccessCard,
                ],
              );
            },
          ),
          const SizedBox(height: 24),

          // Recent Activity
          PortalCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PortalSectionHeader(
                  title: 'Recent Activity',
                  subtitle:
                      'Your latest completed assessments, practice sessions, and updates.',
                  trailing: TextButton(
                    onPressed: () =>
                        onNavigate(StudentPortalPage.skillProgress),
                    child: const Text('Skill Progress'),
                  ),
                ),
                const SizedBox(height: 14),
                PortalEmptyState(
                  icon: Icons.history_rounded,
                  title: 'No recent activity yet',
                  message:
                      'Activities such as completed assessments, coding practice, mock interviews, and resume updates will appear here once recorded.',
                  actionLabel: 'Complete My Profile',
                  onAction: onCompleteProfile,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WelcomeChip extends StatelessWidget {
  const _WelcomeChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: AppColors.brightCyanBlue, size: 14),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.white,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.offWhite,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.softBlue),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.lightBlue,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: AppColors.brightCyanBlue, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: AppColors.darkNavyBlue,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: AppColors.greyBlue,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 13,
                color: AppColors.greyBlue,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
