import 'package:flutter/material.dart';
import 'package:maribel_wellness_centre_application/admin/investors/screens/add_new_investor/widget/add_investor_form_cards.dart';
import 'package:maribel_wellness_centre_application/core/constants/app_colors.dart';
import 'package:sizer/sizer.dart';

/// Subject + Message form for the Custom Messages screen.
class CustomMessagesFormCard extends StatelessWidget {
  const CustomMessagesFormCard({
    super.key,
    required this.formKey,
    required this.subjectController,
    required this.messageController,
    this.enabled = true,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController subjectController;
  final TextEditingController messageController;

  /// False while sending: the fields stay visible but cannot be edited.
  final bool enabled;

  static String? _required(String? value, String error) {
    if (value == null || value.trim().isEmpty) return error;
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: AddInvestorSectionCard(
        title: 'Announcement Details',
        subtitle:
            'Subject and message are required. The announcement is sent to all '
            'active investors.',
        child: Column(
          children: [
            AddInvestorLabeledField(
              label: 'Subject',
              isRequired: true,
              child: AddInvestorTextInput(
                controller: subjectController,
                hint: 'Enter subject',
                enabled: enabled,
                textCapitalization: TextCapitalization.sentences,
                validator: (value) => _required(value, 'Subject is required'),
              ),
            ),
            const SizedBox(height: 14),
            AddInvestorLabeledField(
              label: 'Message',
              isRequired: true,
              child: _MessageTextArea(
                controller: messageController,
                enabled: enabled,
                validator: (value) => _required(value, 'Message is required'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Multiline text area. `AddInvestorTextInput` has no `minLines`, so this
/// reuses its decoration and text style.
class _MessageTextArea extends StatelessWidget {
  const _MessageTextArea({
    required this.controller,
    required this.enabled,
    required this.validator,
  });

  final TextEditingController controller;
  final bool enabled;
  final String? Function(String?) validator;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      enabled: enabled,
      keyboardType: TextInputType.multiline,
      textCapitalization: TextCapitalization.sentences,
      minLines: 6,
      maxLines: 12,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      validator: validator,
      style: TextStyle(
        fontSize: 11.sp,
        fontWeight: FontWeight.w400,
        color: enabled ? AppColors.textPrimary : AppColors.textMuted,
      ),
      decoration: addInvestorInputDecoration('Enter message').copyWith(
        alignLabelWithHint: true,
        filled: !enabled,
        fillColor: enabled ? null : const Color(0xFFF5F4F7),
      ),
    );
  }
}
