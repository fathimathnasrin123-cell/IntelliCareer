import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';
import '../models/user_profile.dart';
import 'field_label.dart';
import 'status_banner.dart';

/// Shared dynamic dropdown fetching approved Staff Advisors from Cloud Firestore.
class StaffAdvisorDropdownField extends StatelessWidget {
  const StaffAdvisorDropdownField({
    super.key,
    required this.advisors,
    required this.selectedUid,
    required this.isLoading,
    required this.loadError,
    required this.enabled,
    required this.onChanged,
    required this.onRefresh,
    this.requiresSelectionFirst = false,
    this.dropdownKey,
  });

  final List<StaffAdvisorOption> advisors;
  final String? selectedUid;
  final bool isLoading;
  final String? loadError;
  final bool enabled;
  final ValueChanged<String?> onChanged;
  final VoidCallback onRefresh;
  final bool requiresSelectionFirst;
  final Key? dropdownKey;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Expanded(
              child: FieldLabel(
                label: 'Select Your Staff Advisor',
                isRequired: true,
              ),
            ),
            TextButton.icon(
              key: const Key('refresh_staff_advisors_button'),
              onPressed: isLoading || !enabled ? null : onRefresh,
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Refresh'),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: const Size(0, 32),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
          ],
        ),
        const Padding(
          padding: EdgeInsets.only(bottom: 8),
          child: Text(
            'Choose the Staff Advisor responsible for your academic class.',
            style: TextStyle(
              color: AppColors.greyBlue,
              fontSize: 12.5,
            ),
          ),
        ),
        if (requiresSelectionFirst)
          const StatusBanner(
            key: Key('select_dept_semester_first_banner'),
            tone: BannerTone.info,
            message:
                'Select your Department and Current Semester above to view matching approved Staff Advisors.',
          )
        else if (isLoading)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.offWhite,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.borderNeutral),
            ),
            child: const Row(
              children: [
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                SizedBox(width: 12),
                Text(
                  'Loading approved Staff Advisors...',
                  style: TextStyle(color: AppColors.greyBlue, fontSize: 13.5),
                ),
              ],
            ),
          )
        else if (loadError != null)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              StatusBanner(
                key: const Key('staff_advisors_error_banner'),
                tone: BannerTone.error,
                title: 'Unable to Load Staff Advisors',
                message: loadError!,
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                key: const Key('retry_staff_advisors_button'),
                onPressed: isLoading || !enabled ? null : onRefresh,
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: const Text('Retry'),
              ),
            ],
          )
        else if (advisors.isEmpty)
          const StatusBanner(
            key: Key('no_staff_advisors_banner'),
            tone: BannerTone.warning,
            title: 'No Approved Staff Advisors Available',
            message:
                'No approved Staff Advisors are available for your selected department and semester. Please contact your college administrator.',
          )
        else
          DropdownButtonFormField<String>(
            key: dropdownKey,
            initialValue: selectedUid,
            isExpanded: true,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            icon: const Icon(
              Icons.keyboard_arrow_down_rounded,
              color: AppColors.greyBlue,
            ),
            dropdownColor: AppColors.white,
            decoration: const InputDecoration(
              hintText: 'Select an approved Staff Advisor',
              prefixIcon: Icon(
                Icons.supervisor_account_outlined,
                color: AppColors.greyBlue,
                size: 20,
              ),
            ),
            items: advisors
                .map(
                  (advisor) => DropdownMenuItem<String>(
                    value: advisor.uid,
                    child: Text(
                      advisor.displayLabel,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(),
            validator: (val) => val == null || val.isEmpty
                ? 'Please select your Staff Advisor.'
                : null,
            onChanged: enabled ? onChanged : null,
          ),
      ],
    );
  }
}
