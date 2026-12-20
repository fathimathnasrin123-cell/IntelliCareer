import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../models/student_profile.dart';
import '../../models/user_profile.dart';
import '../../routing/app_routes.dart';
import '../../services/auth_controller.dart';
import '../../services/student_profile_service.dart';
import '../../widgets/intellicareer_logo.dart';
import 'pages/student_dashboard_home_page.dart';
import 'pages/student_module_pages.dart';
import 'pages/student_profile_page.dart';
import 'student_portal_nav.dart';

/// Complete IntelliCareer Student Portal with responsive sidebar navigation,
/// top bar, home dashboard, Firestore-backed My Profile, and SRS/SDD modules.
class StudentPortalScreen extends StatefulWidget {
  const StudentPortalScreen({
    super.key,
    required this.user,
    required this.authController,
    this.profileService,
  });

  final UserProfile user;
  final AuthController authController;
  final StudentProfileService? profileService;

  @override
  State<StudentPortalScreen> createState() => _StudentPortalScreenState();
}

class _StudentPortalScreenState extends State<StudentPortalScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  late final StudentProfileService _profileService;
  late StudentProfile _profile;
  String? _staffAdvisorName;
  bool _isLoadingProfile = true;

  StudentPortalPage _activePage = StudentPortalPage.dashboard;
  bool _sidebarCollapsed = false;
  bool _openProfileInEditMode = false;

  @override
  void initState() {
    super.initState();
    _profileService = widget.profileService ?? StudentProfileService();
    _profile = StudentProfile.fromUserProfile(widget.user);
    _loadProfileData();
  }

  Future<void> _loadProfileData() async {
    final loaded = await _profileService.loadProfile(widget.user);
    final advisorName = await _profileService.fetchStaffAdvisorName(
      widget.user.assignedStaffAdvisorUid,
    );
    if (!mounted) return;
    setState(() {
      _profile = loaded;
      _staffAdvisorName = advisorName;
      _isLoadingProfile = false;
    });
  }

  Future<void> _handleSaveProfile(StudentProfile updated) async {
    await _profileService.saveProfile(updated);
    if (!mounted) return;
    setState(() {
      _profile = updated;
    });
  }

  Future<void> _handleLogout() async {
    await widget.authController.signOut();
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil(
      AppRoutes.login,
      (route) => false,
    );
  }

  void _selectPage(StudentPortalPage page, {bool editProfile = false}) {
    setState(() {
      _activePage = page;
      _openProfileInEditMode = page == StudentPortalPage.profile && editProfile;
    });
    if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isDesktop = screenWidth >= 960;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppColors.offWhite,
      drawer: isDesktop
          ? null
          : Drawer(
              backgroundColor: AppColors.white,
              child: SafeArea(
                child: _SidebarContent(
                  activePage: _activePage,
                  collapsed: false,
                  showCollapseButton: false,
                  onToggleCollapse: () {},
                  onSelectPage: _selectPage,
                  onLogout: _handleLogout,
                ),
              ),
            ),
      body: Row(
        children: [
          if (isDesktop)
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: _sidebarCollapsed ? 74 : 256,
              decoration: const BoxDecoration(
                color: AppColors.white,
                border: Border(
                  right: BorderSide(color: AppColors.softBlue, width: 1),
                ),
              ),
              child: SafeArea(
                child: _SidebarContent(
                  activePage: _activePage,
                  collapsed: _sidebarCollapsed,
                  showCollapseButton: true,
                  onToggleCollapse: () {
                    setState(() => _sidebarCollapsed = !_sidebarCollapsed);
                  },
                  onSelectPage: _selectPage,
                  onLogout: _handleLogout,
                ),
              ),
            ),
          Expanded(
            child: Column(
              children: [
                _TopNavBar(
                  title: _activePage.title,
                  user: widget.user,
                  profileName: _profile.fullName,
                  isDesktop: isDesktop,
                  onOpenDrawer: () => _scaffoldKey.currentState?.openDrawer(),
                  onNavigate: _selectPage,
                  onLogout: _handleLogout,
                ),
                Expanded(
                  child: _isLoadingProfile
                      ? const Center(
                          child: CircularProgressIndicator(
                            color: AppColors.brightCyanBlue,
                          ),
                        )
                      : _buildActivePage(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActivePage() {
    switch (_activePage) {
      case StudentPortalPage.dashboard:
        return StudentDashboardHomePage(
          profile: _profile,
          onNavigate: _selectPage,
          onCompleteProfile: () =>
              _selectPage(StudentPortalPage.profile, editProfile: false),
        );
      case StudentPortalPage.profile:
        return StudentProfilePage(
          user: widget.user,
          profile: _profile,
          staffAdvisorName: _staffAdvisorName,
          initialEditMode: _openProfileInEditMode,
          onSave: _handleSaveProfile,
        );
      default:
        return StudentModulePage(
          page: _activePage,
          user: widget.user,
          profile: _profile,
          authController: widget.authController,
          onNavigate: _selectPage,
          onLogout: _handleLogout,
        );
    }
  }
}

class _SidebarContent extends StatelessWidget {
  const _SidebarContent({
    required this.activePage,
    required this.collapsed,
    required this.showCollapseButton,
    required this.onToggleCollapse,
    required this.onSelectPage,
    required this.onLogout,
  });

  final StudentPortalPage activePage;
  final bool collapsed;
  final bool showCollapseButton;
  final VoidCallback onToggleCollapse;
  final ValueChanged<StudentPortalPage> onSelectPage;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Brand Header
        Container(
          height: 68,
          padding: EdgeInsets.symmetric(horizontal: collapsed ? 10 : 16),
          decoration: const BoxDecoration(
            border: Border(
              bottom: BorderSide(color: AppColors.softBlue, width: 1),
            ),
          ),
          child: Row(
            mainAxisAlignment:
                collapsed ? MainAxisAlignment.center : MainAxisAlignment.start,
            children: [
              if (collapsed)
                IconButton(
                  tooltip: 'Expand sidebar',
                  onPressed: onToggleCollapse,
                  icon: const Icon(
                    Icons.menu_open_rounded,
                    color: AppColors.darkNavyBlue,
                  ),
                )
              else ...[
                const Expanded(child: IntelliCareerLogo(compact: true)),
                if (showCollapseButton)
                  IconButton(
                    tooltip: 'Collapse sidebar',
                    onPressed: onToggleCollapse,
                    icon: const Icon(
                      Icons.chevron_left_rounded,
                      color: AppColors.greyBlue,
                    ),
                  ),
              ],
            ],
          ),
        ),

        // Scrollable Nav Items
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
            children: [
              for (final item in StudentPortalPage.values)
                _SidebarNavTile(
                  icon: item.icon,
                  label: item.navLabel,
                  selected: activePage == item,
                  collapsed: collapsed,
                  onTap: () => onSelectPage(item),
                ),
            ],
          ),
        ),

        // Logout Footer
        Container(
          padding: const EdgeInsets.all(10),
          decoration: const BoxDecoration(
            border: Border(
              top: BorderSide(color: AppColors.softBlue, width: 1),
            ),
          ),
          child: _SidebarNavTile(
            key: const Key('dashboard_sign_out_button'),
            icon: Icons.logout_rounded,
            label: 'Logout',
            selected: false,
            collapsed: collapsed,
            isDestructive: true,
            onTap: onLogout,
          ),
        ),
      ],
    );
  }
}

class _SidebarNavTile extends StatelessWidget {
  const _SidebarNavTile({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.collapsed,
    required this.onTap,
    this.isDestructive = false,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final bool collapsed;
  final VoidCallback onTap;
  final bool isDestructive;

  @override
  Widget build(BuildContext context) {
    final fgColor = isDestructive
        ? AppColors.errorRed
        : selected
            ? AppColors.white
            : AppColors.darkNavyBlue;
    final iconColor = isDestructive
        ? AppColors.errorRed
        : selected
            ? AppColors.white
            : AppColors.greyBlue;

    final tile = Container(
      margin: const EdgeInsets.only(bottom: 3),
      padding: EdgeInsets.symmetric(
        horizontal: collapsed ? 0 : 12,
        vertical: 10,
      ),
      decoration: BoxDecoration(
        color: selected ? AppColors.darkNavyBlue : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisAlignment:
            collapsed ? MainAxisAlignment.center : MainAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: iconColor),
          if (!collapsed) ...[
            const SizedBox(width: 11),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: fgColor,
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ),
          ],
        ],
      ),
    );

    final ink = InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: tile,
    );

    return collapsed ? Tooltip(message: label, child: ink) : ink;
  }
}

class _TopNavBar extends StatelessWidget {
  const _TopNavBar({
    required this.title,
    required this.user,
    required this.profileName,
    required this.isDesktop,
    required this.onOpenDrawer,
    required this.onNavigate,
    required this.onLogout,
  });

  final String title;
  final UserProfile user;
  final String profileName;
  final bool isDesktop;
  final VoidCallback onOpenDrawer;
  final ValueChanged<StudentPortalPage> onNavigate;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final displayName =
        profileName.trim().isNotEmpty ? profileName.trim() : user.name;
    final initials = displayName.isNotEmpty
        ? displayName.split(' ').map((e) => e[0]).take(2).join().toUpperCase()
        : 'S';

    return Container(
      height: 68,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(
          bottom: BorderSide(color: AppColors.softBlue, width: 1),
        ),
      ),
      child: Row(
        children: [
          if (!isDesktop)
            IconButton(
              onPressed: onOpenDrawer,
              icon: const Icon(
                Icons.menu_rounded,
                color: AppColors.darkNavyBlue,
              ),
            ),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.darkNavyBlue,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),

          // Notifications Bell
          IconButton(
            tooltip: 'Notifications',
            onPressed: () => onNavigate(StudentPortalPage.notifications),
            icon: const Icon(
              Icons.notifications_none_rounded,
              color: AppColors.darkNavyBlue,
            ),
          ),
          const SizedBox(width: 6),

          // Profile Dropdown
          PopupMenuButton<String>(
            tooltip: 'Account menu',
            offset: const Offset(0, 48),
            onSelected: (value) {
              if (value == 'profile') {
                onNavigate(StudentPortalPage.profile);
              } else if (value == 'settings') {
                onNavigate(StudentPortalPage.settings);
              } else if (value == 'logout') {
                onLogout();
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'profile',
                child: Row(
                  children: [
                    Icon(Icons.person_outline_rounded, size: 18),
                    SizedBox(width: 8),
                    Text('My Profile'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'settings',
                child: Row(
                  children: [
                    Icon(Icons.settings_outlined, size: 18),
                    SizedBox(width: 8),
                    Text('Settings'),
                  ],
                ),
              ),
              PopupMenuDivider(),
              PopupMenuItem(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(
                      Icons.logout_rounded,
                      size: 18,
                      color: AppColors.errorRed,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Logout',
                      style: TextStyle(color: AppColors.errorRed),
                    ),
                  ],
                ),
              ),
            ],
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(
                  radius: 17,
                  backgroundColor: AppColors.darkNavyBlue,
                  child: Text(
                    initials,
                    style: const TextStyle(
                      color: AppColors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (isDesktop) ...[
                  const SizedBox(width: 9),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 140),
                    child: Text(
                      displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.darkNavyBlue,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 18,
                    color: AppColors.greyBlue,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
