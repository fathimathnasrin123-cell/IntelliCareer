import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/validators/form_validators.dart';
import '../../../models/account_status.dart';
import '../../../models/user_role.dart';
import '../../../services/auth_controller.dart';
import '../../../services/auth_service.dart';
import '../../../widgets/app_text_field.dart';
import '../../../widgets/password_field_with_rules.dart';
import '../../../widgets/primary_button.dart';
import '../../../widgets/status_banner.dart';

/// Administrator registration and provisioning form containing only Full Name,
/// Email Address, Password, and Confirm Password.
///
/// Public submissions strictly create PENDING accounts awaiting approval from
/// an existing approved Administrator. Approved signed-in Administrators may
/// continue provisioning approved accounts via the trusted backend.
class AdministratorRegistrationForm extends StatefulWidget {
  const AdministratorRegistrationForm({
    super.key,
    required this.authController,
    required this.onSuccess,
  });

  final AuthController authController;
  final ValueChanged<AuthActionResult> onSuccess;

  @override
  State<AdministratorRegistrationForm> createState() =>
      _AdministratorRegistrationFormState();
}

class _AdministratorRegistrationFormState
    extends State<AdministratorRegistrationForm> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  String? _errorMessage;

  bool get _isAuthorizedAdmin =>
      widget.authController.isAuthenticated &&
      widget.authController.currentUser?.role == UserRole.administrator &&
      widget.authController.currentUser?.accountStatus ==
          AccountStatus.approved;

  bool get _isFormValid {
    return FormValidators.validateFullName(
              _nameController.text,
              label: 'Full Name',
            ) ==
            null &&
        FormValidators.validateEmail(_emailController.text) == null &&
        FormValidators.validatePassword(_passwordController.text) == null &&
        FormValidators.validateConfirmPassword(
              _confirmPasswordController.text,
              _passwordController.text,
            ) ==
            null;
  }

  bool _isLocalSubmitting = false;

  Future<void> _submit() async {
    if (_isLocalSubmitting || widget.authController.isSubmitting) return;
    setState(() => _errorMessage = null);
    if (!(_formKey.currentState?.validate() ?? false) || !_isFormValid) {
      return;
    }

    setState(() => _isLocalSubmitting = true);
    try {
      final request = RegistrationRequest(
        role: UserRole.administrator,
        name: _nameController.text.trim(),
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      final result = await widget.authController.register(request);
      if (!mounted) return;
      if (result.success) {
        widget.onSuccess(result);
      } else {
        setState(() => _errorMessage = result.message);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = 'Registration failed: ${e.toString()}');
    } finally {
      if (mounted) {
        setState(() => _isLocalSubmitting = false);
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isSubmitting =
        _isLocalSubmitting || widget.authController.isSubmitting;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StatusBanner(
            key: const Key('admin_provisioning_security_banner'),
            tone: _isAuthorizedAdmin ? BannerTone.info : BannerTone.warning,
            title: _isAuthorizedAdmin
                ? 'Authorized Administrator Provisioning'
                : 'Administrator Approval Required',
            message: _isAuthorizedAdmin
                ? 'This Administrator account will be provisioned securely through the trusted backend.'
                : 'Submitted Administrator registrations remain pending until approved by an existing approved Administrator. No Administrator access is granted until approved.',
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 16),
            StatusBanner(
              tone: BannerTone.error,
              title: _isAuthorizedAdmin
                  ? 'Provisioning Error'
                  : 'Registration Error',
              message: _errorMessage!,
            ),
          ],
          const SizedBox(height: 18),
          AppTextField(
            key: const Key('admin_name_field'),
            label: 'Full Name',
            controller: _nameController,
            hintText: 'Enter administrator full name',
            enabled: !isSubmitting,
            prefixIcon: const Icon(
              Icons.admin_panel_settings_outlined,
              color: AppColors.greyBlue,
              size: 20,
            ),
            validator: (val) =>
                FormValidators.validateFullName(val, label: 'Full Name'),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          AppTextField(
            key: const Key('admin_email_field'),
            label: 'Email Address',
            controller: _emailController,
            hintText: 'admin@intellicareer.edu',
            keyboardType: TextInputType.emailAddress,
            enabled: !isSubmitting,
            prefixIcon: const Icon(
              Icons.mail_outline_rounded,
              color: AppColors.greyBlue,
              size: 20,
            ),
            validator: FormValidators.validateEmail,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          PasswordAndConfirmFields(
            passwordController: _passwordController,
            confirmPasswordController: _confirmPasswordController,
            enabled: !isSubmitting,
            onChanged: () => setState(() {}),
          ),
          const SizedBox(height: 24),
          PrimaryButton(
            key: const Key('admin_submit_button'),
            label: _isAuthorizedAdmin
                ? 'Provision Administrator'
                : 'Create Account',
            isLoading: isSubmitting,
            onPressed: _isFormValid ? _submit : null,
          ),
        ],
      ),
    );
  }
}
