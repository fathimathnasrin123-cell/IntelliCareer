import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../models/student_profile.dart';
import '../../../models/user_profile.dart';
import '../../../services/auth_controller.dart';
import '../student_portal_nav.dart';
import '../widgets/student_portal_widgets.dart';

/// Builds the dedicated page for each non-dashboard, non-profile portal module.
class StudentModulePage extends StatelessWidget {
  const StudentModulePage({
    super.key,
    required this.page,
    required this.user,
    required this.profile,
    required this.authController,
    required this.onNavigate,
    required this.onLogout,
  });

  final StudentPortalPage page;
  final UserProfile user;
  final StudentProfile profile;
  final AuthController authController;
  final ValueChanged<StudentPortalPage> onNavigate;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: switch (page) {
        StudentPortalPage.trainingAndDevelopment =>
          const _TrainingAndDevelopmentPage(),
        StudentPortalPage.companyPrep => const _CompanyPreparationPage(),
        StudentPortalPage.quizAndAssessment => const _QuizAndAssessmentPage(),
        StudentPortalPage.resumeBuilder => _ResumeBuilderPreviewPage(
            profile: profile,
            onEditProfile: () => onNavigate(StudentPortalPage.profile),
          ),
        StudentPortalPage.mockInterview => const _MockInterviewPage(),
        StudentPortalPage.skillProgress => _SkillProgressPage(profile: profile),
        StudentPortalPage.jobRecommendations => _StructuredModuleView(
            title: 'Job Recommendations',
            subtitle:
                'Opportunities matched to your saved skills, academic info, and career preferences.',
            bannerMessage:
                'Job recommendation feed is pending backend integration. Recommendations do not guarantee job availability or placement.',
            topics: const [
              'Role & Company Match',
              'Required Skills Overview',
              'Academic Eligibility Check',
              'Job Description Details',
            ],
            emptyTitle: 'No job recommendations available yet',
            emptyMessage:
                'Keep your skills, CGPA, and career preferences updated in My Profile so matching jobs can be surfaced when published.',
          ),
        StudentPortalPage.notifications => _StructuredModuleView(
            title: 'Notifications',
            subtitle:
                'Profile approval updates, new learning activities, assessment alerts, and placement announcements.',
            bannerMessage:
                'Real-time notification stream is pending backend integration.',
            topics: const [
              'Account & Approval Updates',
              'Assessment Announcements',
              'Placement Announcements',
              'Learning Reminders',
            ],
            emptyTitle: 'No unread notifications',
            emptyMessage:
                'You are all caught up. New announcements will appear here.',
          ),
        StudentPortalPage.settings => _SettingsPage(
            user: user,
            authController: authController,
            onLogout: onLogout,
          ),
        _ => const SizedBox.shrink(),
      },
    );
  }
}

/// Combined Training & Development module with 3 sections:
/// Aptitude & Reasoning, Coding & Technical, and written-only English Communication.
class _TrainingAndDevelopmentPage extends StatefulWidget {
  const _TrainingAndDevelopmentPage();

  @override
  State<_TrainingAndDevelopmentPage> createState() =>
      _TrainingAndDevelopmentPageState();
}

class _TrainingAndDevelopmentPageState
    extends State<_TrainingAndDevelopmentPage> {
  int _selectedTab = 0;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const PortalSectionHeader(
          title: 'Training & Development',
          subtitle:
              'Practice Aptitude & Reasoning, Coding & Technical, and written English Communication exams.',
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            ChoiceChip(
              label: const Text('Aptitude & Reasoning'),
              selected: _selectedTab == 0,
              selectedColor: AppColors.darkNavyBlue,
              labelStyle: TextStyle(
                color:
                    _selectedTab == 0 ? AppColors.white : AppColors.darkNavyBlue,
                fontWeight: FontWeight.w600,
              ),
              onSelected: (_) => setState(() => _selectedTab = 0),
            ),
            ChoiceChip(
              label: const Text('Coding & Technical'),
              selected: _selectedTab == 1,
              selectedColor: AppColors.darkNavyBlue,
              labelStyle: TextStyle(
                color:
                    _selectedTab == 1 ? AppColors.white : AppColors.darkNavyBlue,
                fontWeight: FontWeight.w600,
              ),
              onSelected: (_) => setState(() => _selectedTab = 1),
            ),
            ChoiceChip(
              label: const Text('English Communication'),
              selected: _selectedTab == 2,
              selectedColor: AppColors.darkNavyBlue,
              labelStyle: TextStyle(
                color:
                    _selectedTab == 2 ? AppColors.white : AppColors.darkNavyBlue,
                fontWeight: FontWeight.w600,
              ),
              onSelected: (_) => setState(() => _selectedTab = 2),
            ),
          ],
        ),
        const SizedBox(height: 20),
        if (_selectedTab == 0)
          const _StructuredModuleView(
            title: 'Aptitude & Reasoning',
            subtitle:
                'Quantitative Aptitude, Logical Reasoning, Verbal Reasoning, practice questions, timed tests, and performance tracking.',
            bannerMessage:
                'Question bank and timed test backend are pending integration. No dummy scores are displayed.',
            topics: [
              'Quantitative Aptitude',
              'Logical Reasoning',
              'Verbal Reasoning',
              'Practice Questions',
              'Timed Practice Tests',
              'Performance Tracking',
            ],
            emptyTitle: 'No aptitude attempts recorded yet',
            emptyMessage:
                'Your completed aptitude tests, scores, and explanations will appear here.',
          )
        else if (_selectedTab == 1)
          const _StructuredModuleView(
            title: 'Coding & Technical',
            subtitle:
                'Programming Fundamentals, Data Structures & Algorithms, technical MCQs, coding problems, and practice tests.',
            bannerMessage:
                'Judge0 code execution and evaluation service is pending backend integration.',
            topics: [
              'Programming Fundamentals',
              'Data Structures and Algorithms',
              'Programming Language Practice',
              'Technical MCQs',
              'Coding Problems',
              'Practice Tests',
            ],
            emptyTitle: 'No coding submissions yet',
            emptyMessage:
                'Your coding attempts, test-case results, and performance history will appear here.',
          )
        else
          const _StructuredModuleView(
            title: 'English Communication (Written Exam Practice)',
            subtitle:
                'Strictly written English examination practice: Reading Comprehension, Grammar, Vocabulary, Sentence Correction, Fill in the Blanks, and MCQs.',
            bannerMessage:
                'English examination question bank backend is pending integration. This module contains written questions only (no audio or speaking).',
            topics: [
              'Reading Comprehension',
              'Grammar',
              'Vocabulary',
              'Sentence Correction',
              'Fill in the Blanks',
              'Verbal Ability',
              'English MCQ Questions',
            ],
            emptyTitle: 'No English exams completed yet',
            emptyMessage:
                'Your completed written English tests, scores, and explanations will appear here.',
          ),
      ],
    );
  }
}

/// Company-specific placement examination practice (no interview rounds).
class _CompanyPreparationPage extends StatefulWidget {
  const _CompanyPreparationPage();

  @override
  State<_CompanyPreparationPage> createState() =>
      _CompanyPreparationPageState();
}

class _CompanyPreparationPageState extends State<_CompanyPreparationPage> {
  static const List<String> _companies = [
    'TCS',
    'Wipro',
    'Infosys',
    'Accenture',
    'Cognizant',
    'Capgemini',
    'HCL',
  ];

  String _selectedCompany = 'TCS';

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const PortalSectionHeader(
          title: 'Company Preparation',
          subtitle:
              'Select a company to practice Aptitude & Reasoning, written English Communication, and Coding.',
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: _companies.map((company) {
            final selected = _selectedCompany == company;
            return ChoiceChip(
              label: Text(company),
              selected: selected,
              selectedColor: AppColors.brightCyanBlue,
              labelStyle: TextStyle(
                color: selected ? AppColors.white : AppColors.darkNavyBlue,
                fontWeight: FontWeight.w600,
              ),
              onSelected: (_) => setState(() => _selectedCompany = company),
            );
          }).toList(),
        ),
        const SizedBox(height: 20),
        BackendStatusBanner(
          message:
              'Company-specific question banks for $_selectedCompany can be uploaded and managed by the Placement Coordinator. No interview rounds are included here.',
        ),
        const SizedBox(height: 20),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: const [
            _CategoryChip(label: 'Aptitude and Reasoning Practice'),
            _CategoryChip(label: 'English Communication Practice'),
            _CategoryChip(label: 'Coding Practice'),
          ],
        ),
        const SizedBox(height: 20),
        PortalCard(
          child: PortalEmptyState(
            icon: Icons.business_center_outlined,
            title: 'No $_selectedCompany question bank published yet',
            message:
                'Once your Placement Coordinator uploads $_selectedCompany practice tests for Aptitude, English Communication, and Coding, they will appear here.',
          ),
        ),
      ],
    );
  }
}

/// Quiz & Assessment with integrated AI Question Practice (no English category).
class _QuizAndAssessmentPage extends StatefulWidget {
  const _QuizAndAssessmentPage();

  @override
  State<_QuizAndAssessmentPage> createState() => _QuizAndAssessmentPageState();
}

class _QuizAndAssessmentPageState extends State<_QuizAndAssessmentPage> {
  static const Map<String, List<String>> _categoryTopics = {
    'Aptitude': [
      'Percentages & Ratios',
      'Time, Speed & Distance',
      'Probability',
      'Logical Puzzles',
    ],
    'Core Subjects': [
      'Operating Systems',
      'Database Management (SQL)',
      'Computer Networks',
      'Object-Oriented Programming',
    ],
    'Programming Basics': [
      'Variables & Control Flow',
      'Functions & Recursion',
      'Arrays & Strings',
      'Data Structures Intro',
    ],
  };

  String _selectedCategory = 'Aptitude';
  String _selectedTopic = 'Percentages & Ratios';
  String _selectedDifficulty = 'Medium';

  @override
  Widget build(BuildContext context) {
    final topics = _categoryTopics[_selectedCategory]!;
    if (!topics.contains(_selectedTopic)) {
      _selectedTopic = topics.first;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const PortalSectionHeader(
          title: 'Quiz & Assessment',
          subtitle:
              'Take category quizzes and generate topic-based AI practice questions inside one module.',
        ),
        const SizedBox(height: 16),
        const BackendStatusBanner(
          message:
              'AI question generation and automated score persistence are pending Python backend integration. API credentials remain secured on the backend.',
        ),
        const SizedBox(height: 20),
        PortalCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'AI Question Practice Setup',
                style: TextStyle(
                  color: AppColors.darkNavyBlue,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                '1. Select Category',
                style: TextStyle(
                  color: AppColors.greyBlue,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _categoryTopics.keys.map((cat) {
                  final selected = _selectedCategory == cat;
                  return ChoiceChip(
                    label: Text(cat),
                    selected: selected,
                    selectedColor: AppColors.darkNavyBlue,
                    labelStyle: TextStyle(
                      color:
                          selected ? AppColors.white : AppColors.darkNavyBlue,
                      fontWeight: FontWeight.w600,
                    ),
                    onSelected: (_) {
                      setState(() {
                        _selectedCategory = cat;
                        _selectedTopic = _categoryTopics[cat]!.first;
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              const Text(
                '2. Select Topic',
                style: TextStyle(
                  color: AppColors.greyBlue,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _selectedTopic,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                items: topics
                    .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _selectedTopic = v);
                },
              ),
              const SizedBox(height: 16),
              const Text(
                '3. Choose Difficulty',
                style: TextStyle(
                  color: AppColors.greyBlue,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: ['Easy', 'Medium', 'Hard'].map((diff) {
                  final selected = _selectedDifficulty == diff;
                  return ChoiceChip(
                    label: Text(diff),
                    selected: selected,
                    selectedColor: AppColors.brightCyanBlue,
                    labelStyle: TextStyle(
                      color:
                          selected ? AppColors.white : AppColors.darkNavyBlue,
                      fontWeight: FontWeight.w600,
                    ),
                    onSelected: (_) =>
                        setState(() => _selectedDifficulty = diff),
                  );
                }).toList(),
              ),
              const SizedBox(height: 18),
              ElevatedButton.icon(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'AI practice backend is pending for $_selectedCategory • $_selectedTopic ($_selectedDifficulty).',
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.auto_awesome_outlined, size: 18),
                label: const Text('Start Practice Session'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.darkNavyBlue,
                  foregroundColor: AppColors.white,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        const PortalCard(
          child: PortalEmptyState(
            icon: Icons.history_rounded,
            title: 'No quizzes completed yet',
            message:
                'Your previous attempts, scores, topic-wise performance, and explanations will be tracked here.',
          ),
        ),
      ],
    );
  }
}

/// Mock Interview module: HR Interview, Technical Interview, and Feedback.
/// Cleanly separates the question card from recording controls so toggling
/// recording never shifts, hides, or overlaps the active question.
class _MockInterviewPage extends StatefulWidget {
  const _MockInterviewPage();

  @override
  State<_MockInterviewPage> createState() => _MockInterviewPageState();
}

class _MockInterviewPageState extends State<_MockInterviewPage> {
  static const Map<String, List<String>> _questionsByType = {
    'HR Interview': [
      'Tell me about yourself and your academic background.',
      'What are your greatest strengths and one area you are actively improving?',
      'Describe a challenging team project and how you contributed to solving it.',
      'Why are you interested in starting your career with a technology organization?',
    ],
    'Technical Interview': [
      'Explain the difference between object-oriented programming pillars with an example.',
      'How do arrays, linked lists, and hash maps differ in time complexity?',
      'Explain normalization in relational databases and why it matters.',
      'Walk through how you debug an application that crashes or returns wrong output.',
    ],
  };

  String _interviewType = 'HR Interview'; // 'HR Interview' | 'Technical Interview' | 'Feedback'
  bool _started = false;
  bool _submitted = false;
  bool _isRecording = false;
  int _currentIndex = 0;
  final Map<int, TextEditingController> _answerControllers = {};
  final List<_MockInterviewAttempt> _attempts = [];

  @override
  void dispose() {
    for (final ctrl in _answerControllers.values) {
      ctrl.dispose();
    }
    super.dispose();
  }

  TextEditingController _controllerFor(int index) {
    return _answerControllers.putIfAbsent(index, TextEditingController.new);
  }

  void _startInterview() {
    setState(() {
      _started = true;
      _submitted = false;
      _isRecording = false;
      _currentIndex = 0;
    });
  }

  void _submitInterview(List<String> questions) {
    final answers = List<String>.generate(
      questions.length,
      (i) => _controllerFor(i).text.trim(),
    );
    setState(() {
      _isRecording = false;
      _submitted = true;
      _attempts.insert(
        0,
        _MockInterviewAttempt(
          interviewType: _interviewType,
          completedAt: DateTime.now(),
          questions: List<String>.from(questions),
          answers: answers,
        ),
      );
    });
  }

  void _resetInterview() {
    for (final ctrl in _answerControllers.values) {
      ctrl.clear();
    }
    setState(() {
      _started = false;
      _submitted = false;
      _isRecording = false;
      _currentIndex = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isFeedbackTab = _interviewType == 'Feedback';
    final questions = isFeedbackTab
        ? const <String>[]
        : _questionsByType[_interviewType]!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const PortalSectionHeader(
          title: 'Mock Interview',
          subtitle:
              'Practice HR and Technical interviews or review your interview Feedback.',
        ),
        const SizedBox(height: 16),
        const BackendStatusBanner(
          message:
              'Native microphone audio capture, speech-to-text transcription, and AI vocal delivery evaluation require the audio plugin and Python backend. Indicative vocal expression insights are not definitive psychological conclusions.',
        ),
        const SizedBox(height: 20),

        if (!_started) ...[
          PortalCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Select Section',
                  style: TextStyle(
                    color: AppColors.darkNavyBlue,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    'HR Interview',
                    'Technical Interview',
                    'Feedback',
                  ].map((type) {
                    final selected = _interviewType == type;
                    return ChoiceChip(
                      label: Text(type),
                      selected: selected,
                      selectedColor: AppColors.darkNavyBlue,
                      labelStyle: TextStyle(
                        color:
                            selected ? AppColors.white : AppColors.darkNavyBlue,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: (_) => setState(() => _interviewType = type),
                    );
                  }).toList(),
                ),
                if (!isFeedbackTab) ...[
                  const SizedBox(height: 18),
                  ElevatedButton.icon(
                    key: const Key('start_mock_interview_button'),
                    onPressed: _startInterview,
                    icon: const Icon(Icons.play_arrow_rounded, size: 20),
                    label: Text('Start $_interviewType'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.brightCyanBlue,
                      foregroundColor: AppColors.white,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (isFeedbackTab) ...[
            const SizedBox(height: 18),
            _buildFeedbackList(),
          ],
        ] else if (!_submitted) ...[
          // Question Card (fixed, clearly separated from recording controls)
          PortalCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        '$_interviewType • Question ${_currentIndex + 1} of ${questions.length}',
                        style: const TextStyle(
                          color: AppColors.brightCyanBlue,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: _resetInterview,
                      child: const Text('Exit'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.offWhite,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.softBlue),
                  ),
                  child: Text(
                    questions[_currentIndex],
                    style: const TextStyle(
                      color: AppColors.darkNavyBlue,
                      fontSize: 16.5,
                      fontWeight: FontWeight.w700,
                      height: 1.4,
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Dedicated Recording Controls Bar
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: _isRecording
                        ? AppColors.errorRed.withValues(alpha: 0.08)
                        : AppColors.lightBlue,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: _isRecording
                          ? AppColors.errorRed.withValues(alpha: 0.4)
                          : AppColors.softBlue,
                    ),
                  ),
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 10,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      ElevatedButton.icon(
                        onPressed: () {
                          setState(() => _isRecording = !_isRecording);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                _isRecording
                                    ? 'Live microphone recording requires a native audio plugin and backend upload service.'
                                    : 'Recording stopped.',
                              ),
                            ),
                          );
                        },
                        icon: Icon(
                          _isRecording ? Icons.stop_rounded : Icons.mic_rounded,
                          size: 18,
                        ),
                        label: Text(
                          _isRecording ? 'Stop Recording' : 'Start Recording',
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _isRecording
                              ? AppColors.errorRed
                              : AppColors.darkNavyBlue,
                          foregroundColor: AppColors.white,
                        ),
                      ),
                      Text(
                        _isRecording
                            ? 'Recording active — question stays visible above'
                            : 'Ready to record your answer',
                        style: TextStyle(
                          color: _isRecording
                              ? AppColors.errorRed
                              : AppColors.greyBlue,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                TextField(
                  controller: _controllerFor(_currentIndex),
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Your Response / Transcript Notes',
                    hintText: 'Type your answer here to review in your feedback...',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 12,
                  runSpacing: 10,
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    if (_currentIndex > 0)
                      OutlinedButton(
                        onPressed: () => setState(() {
                          _isRecording = false;
                          _currentIndex--;
                        }),
                        child: const Text('Previous'),
                      ),
                    if (_currentIndex < questions.length - 1)
                      ElevatedButton(
                        onPressed: () => setState(() {
                          _isRecording = false;
                          _currentIndex++;
                        }),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.darkNavyBlue,
                          foregroundColor: AppColors.white,
                        ),
                        child: const Text('Next Question'),
                      )
                    else
                      ElevatedButton.icon(
                        key: const Key('submit_mock_interview_button'),
                        onPressed: () => _submitInterview(questions),
                        icon: const Icon(Icons.check_circle_outline, size: 18),
                        label: const Text('Submit Interview'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.successGreen,
                          foregroundColor: AppColors.white,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ] else ...[
          PortalCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$_interviewType Completed',
                  style: const TextStyle(
                    color: AppColors.successGreen,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Your interview has been saved in Feedback for this session. AI answer evaluation and indicative vocal delivery feedback (speaking pace, voice clarity, confidence indicators, and expression patterns) will appear once the speech analysis backend is connected.',
                  style: TextStyle(
                    color: AppColors.greyBlue,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
                const Divider(height: 24, color: AppColors.softBlue),
                for (int i = 0; i < questions.length; i++) ...[
                  Text(
                    'Q${i + 1}: ${questions[i]}',
                    style: const TextStyle(
                      color: AppColors.darkNavyBlue,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _controllerFor(i).text.trim().isNotEmpty
                        ? _controllerFor(i).text.trim()
                        : 'No response entered.',
                    style: const TextStyle(
                      color: AppColors.greyBlue,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    ElevatedButton(
                      onPressed: () {
                        setState(() {
                          _started = false;
                          _submitted = false;
                          _interviewType = 'Feedback';
                        });
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.brightCyanBlue,
                        foregroundColor: AppColors.white,
                      ),
                      child: const Text('View Feedback'),
                    ),
                    OutlinedButton(
                      onPressed: _resetInterview,
                      child: const Text('Start Another Interview'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildFeedbackList() {
    if (_attempts.isEmpty) {
      return const PortalCard(
        child: PortalEmptyState(
          icon: Icons.feedback_outlined,
          title: 'No interview feedback yet',
          message:
              'Complete an HR Interview or Technical Interview to view your question-wise responses and speech delivery feedback here.',
        ),
      );
    }

    return Column(
      children: _attempts.map((attempt) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: PortalCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${attempt.interviewType} Feedback',
                  style: const TextStyle(
                    color: AppColors.darkNavyBlue,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Answered ${attempt.answers.where((a) => a.isNotEmpty).length} of ${attempt.questions.length} questions • AI vocal delivery analysis pending backend',
                  style: const TextStyle(
                    color: AppColors.greyBlue,
                    fontSize: 12.5,
                  ),
                ),
                const Divider(height: 20, color: AppColors.softBlue),
                for (int i = 0; i < attempt.questions.length; i++) ...[
                  Text(
                    'Q${i + 1}: ${attempt.questions[i]}',
                    style: const TextStyle(
                      color: AppColors.darkNavyBlue,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    attempt.answers[i].isNotEmpty
                        ? attempt.answers[i]
                        : 'No response entered.',
                    style: const TextStyle(
                      color: AppColors.greyBlue,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _MockInterviewAttempt {
  const _MockInterviewAttempt({
    required this.interviewType,
    required this.completedAt,
    required this.questions,
    required this.answers,
  });

  final String interviewType;
  final DateTime completedAt;
  final List<String> questions;
  final List<String> answers;
}

/// Skill Progress page: NO Skill Gap Analysis.
/// Contains only Skill Assessment History, Previous Scores, and Placement Readiness Summary.
class _SkillProgressPage extends StatelessWidget {
  const _SkillProgressPage({required this.profile});

  final StudentProfile profile;

  @override
  Widget build(BuildContext context) {
    final completion = profile.completionPercentage;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const PortalSectionHeader(
          title: 'Skill Progress',
          subtitle:
              'Review your skill assessment history, previous scores, and placement readiness summary.',
        ),
        const SizedBox(height: 20),
        PortalCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Placement Readiness Summary',
                style: TextStyle(
                  color: AppColors.darkNavyBlue,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              PortalProgressRow(
                label: 'Profile Completion',
                value: completion / 100.0,
                statusText: '$completion%',
                color: completion >= 80
                    ? AppColors.successGreen
                    : AppColors.brightCyanBlue,
              ),
              const PortalProgressRow(
                label: 'Completed Activities',
                value: 0,
                statusText: '0 completed',
                color: AppColors.darkNavyBlue,
              ),
              const PortalProgressRow(
                label: 'Assessment Results',
                value: 0,
                statusText: 'No assessments yet',
                color: AppColors.warningAmber,
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const PortalCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Previous Scores',
                style: TextStyle(
                  color: AppColors.darkNavyBlue,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: 12),
              PortalProgressRow(
                label: 'Aptitude',
                value: 0,
                statusText: 'No score yet',
              ),
              PortalProgressRow(
                label: 'Coding',
                value: 0,
                statusText: 'No score yet',
              ),
              PortalProgressRow(
                label: 'Core Subjects',
                value: 0,
                statusText: 'No score yet',
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const PortalCard(
          child: PortalEmptyState(
            icon: Icons.history_rounded,
            title: 'No skill assessment history yet',
            message:
                'Previous assessment dates, categories, and scores will appear here once you complete assessments.',
          ),
        ),
      ],
    );
  }
}

class _StructuredModuleView extends StatelessWidget {
  const _StructuredModuleView({
    required this.title,
    required this.subtitle,
    required this.bannerMessage,
    required this.topics,
    required this.emptyTitle,
    required this.emptyMessage,
  });

  final String title;
  final String subtitle;
  final String bannerMessage;
  final List<String> topics;
  final String emptyTitle;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PortalSectionHeader(title: title, subtitle: subtitle),
        const SizedBox(height: 16),
        BackendStatusBanner(message: bannerMessage),
        const SizedBox(height: 20),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: topics.map((t) => _CategoryChip(label: t)).toList(),
        ),
        const SizedBox(height: 20),
        PortalCard(
          child: PortalEmptyState(
            icon: Icons.layers_outlined,
            title: emptyTitle,
            message: emptyMessage,
          ),
        ),
      ],
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.softBlue),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: AppColors.darkNavyBlue,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _ResumeBuilderPreviewPage extends StatelessWidget {
  const _ResumeBuilderPreviewPage({
    required this.profile,
    required this.onEditProfile,
  });

  final StudentProfile profile;
  final VoidCallback onEditProfile;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PortalSectionHeader(
          title: 'Resume Builder',
          subtitle:
              'Automatically reuses your saved My Profile information — no duplicate database.',
          trailing: OutlinedButton.icon(
            onPressed: onEditProfile,
            icon: const Icon(Icons.edit_outlined, size: 18),
            label: const Text('Update Profile Data'),
          ),
        ),
        const SizedBox(height: 16),
        const BackendStatusBanner(
          message:
              'Resume content generation, improvement suggestions, and PDF export are pending Python backend integration.',
        ),
        const SizedBox(height: 20),
        PortalCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                profile.fullName.isNotEmpty ? profile.fullName : 'Your Name',
                style: const TextStyle(
                  color: AppColors.darkNavyBlue,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${profile.email}${profile.phoneNumber.isNotEmpty ? ' • ${profile.phoneNumber}' : ''}',
                style: const TextStyle(
                  color: AppColors.greyBlue,
                  fontSize: 13,
                ),
              ),
              const Divider(height: 24, color: AppColors.softBlue),
              Text(
                'Education: ${profile.department.isNotEmpty ? profile.department : "Not set"} • Batch ${profile.academicYear.isNotEmpty ? profile.academicYear : "Not set"}${profile.cgpa != null ? " • CGPA ${profile.cgpa}" : ""}',
                style: const TextStyle(
                  color: AppColors.darkNavyBlue,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Skills: ${profile.skills.isNotEmpty ? profile.skills.join(', ') : 'No skills added yet'}',
                style: const TextStyle(
                  color: AppColors.greyBlue,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Projects: ${profile.projects.isNotEmpty ? profile.projects.map((p) => p.title).join(', ') : 'No projects added yet'}',
                style: const TextStyle(
                  color: AppColors.greyBlue,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SettingsPage extends StatefulWidget {
  const _SettingsPage({
    required this.user,
    required this.authController,
    required this.onLogout,
  });

  final UserProfile user;
  final AuthController authController;
  final VoidCallback onLogout;

  @override
  State<_SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<_SettingsPage> {
  bool _sendingReset = false;
  String? _resetMessage;
  bool _resetIsError = false;

  Future<void> _sendPasswordReset() async {
    setState(() {
      _sendingReset = true;
      _resetMessage = null;
    });
    final res = await widget.authController.sendPasswordReset(widget.user.email);
    if (!mounted) return;
    setState(() {
      _sendingReset = false;
      _resetMessage = res.message;
      _resetIsError = !res.success;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const PortalSectionHeader(
          title: 'Settings',
          subtitle: 'Manage your account security and session.',
        ),
        const SizedBox(height: 18),
        PortalCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Account Information',
                style: TextStyle(
                  color: AppColors.darkNavyBlue,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Name: ${widget.user.name}',
                style: const TextStyle(
                  color: AppColors.darkNavyBlue,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Email: ${widget.user.email}',
                style: const TextStyle(color: AppColors.greyBlue, fontSize: 14),
              ),
              const SizedBox(height: 6),
              Text(
                'Role: ${widget.user.role.displayName} • Status: ${widget.user.accountStatus.displayLabel}',
                style: const TextStyle(color: AppColors.greyBlue, fontSize: 14),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        PortalCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Security & Password',
                style: TextStyle(
                  color: AppColors.darkNavyBlue,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Send a secure password reset link to your verified email via Firebase Authentication.',
                style: TextStyle(color: AppColors.greyBlue, fontSize: 13),
              ),
              const SizedBox(height: 14),
              ElevatedButton.icon(
                onPressed: _sendingReset ? null : _sendPasswordReset,
                icon: const Icon(Icons.lock_reset_rounded, size: 18),
                label: Text(
                  _sendingReset
                      ? 'Sending Reset Email...'
                      : 'Send Password Reset Email',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.darkNavyBlue,
                  foregroundColor: AppColors.white,
                ),
              ),
              if (_resetMessage != null) ...[
                const SizedBox(height: 10),
                Text(
                  _resetMessage!,
                  style: TextStyle(
                    color: _resetIsError
                        ? AppColors.errorRed
                        : AppColors.successGreen,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        PortalCard(
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'Sign out from your current IntelliCareer session.',
                  style: TextStyle(color: AppColors.greyBlue, fontSize: 13.5),
                ),
              ),
              OutlinedButton.icon(
                onPressed: widget.onLogout,
                icon: const Icon(Icons.logout_rounded, size: 18),
                label: const Text('Logout'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
