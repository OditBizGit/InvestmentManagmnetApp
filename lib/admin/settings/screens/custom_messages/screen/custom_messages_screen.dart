import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:maribel_wellness_centre_application/admin/settings/screens/custom_messages/cubit/custom_messages_cubit.dart';
import 'package:maribel_wellness_centre_application/admin/settings/screens/custom_messages/repository/announcement_repository.dart';
import 'package:maribel_wellness_centre_application/admin/settings/screens/custom_messages/screen/widgets/announcement_summary_card.dart';
import 'package:maribel_wellness_centre_application/admin/settings/screens/custom_messages/screen/widgets/custom_messages_form_card.dart';
import 'package:maribel_wellness_centre_application/admin/settings/screens/custom_messages/screen/widgets/send_announcement_confirm_dialog.dart';
import 'package:maribel_wellness_centre_application/core/constants/app_colors.dart';
import 'package:maribel_wellness_centre_application/core/network/service_locator.dart';
import 'package:maribel_wellness_centre_application/core/utils/app_toast.dart';
import 'package:sizer/sizer.dart';

class CustomMessagesScreen extends StatelessWidget {
  const CustomMessagesScreen({super.key, this.onBack});

  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider<AnnouncementRepository>(
      create: (_) => AnnouncementRepository(dio: getIt<Dio>()),
      child: BlocProvider(
        create: (context) => CustomMessagesCubit(
          repository: context.read<AnnouncementRepository>(),
        ),
        child: _CustomMessagesView(onBack: onBack),
      ),
    );
  }
}

class _CustomMessagesView extends StatefulWidget {
  const _CustomMessagesView({this.onBack});

  final VoidCallback? onBack;

  @override
  State<_CustomMessagesView> createState() => _CustomMessagesViewState();
}

class _CustomMessagesViewState extends State<_CustomMessagesView> {
  static const String _toastTitle = 'Custom Messages';

  GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final _subjectController = TextEditingController();
  final _messageController = TextEditingController();

  /// True from the tap on Send until the confirmation dialog is closed.
  bool _isDialogOpen = false;

  @override
  void dispose() {
    _subjectController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  void _handleBack() {
    if (widget.onBack != null) {
      widget.onBack!();
      return;
    }
    Navigator.of(context).maybePop();
  }

  void _resetForm() {
    FocusScope.of(context).unfocus();
    _subjectController.clear();
    _messageController.clear();
    // Remount the Form so AutovalidateMode.onUserInteraction fields do not
    // show errors after the controllers are cleared.
    setState(() => _formKey = GlobalKey<FormState>());
  }

  Future<void> _handleSend() async {
    if (_isDialogOpen) return;
    final cubit = context.read<CustomMessagesCubit>();
    if (cubit.state is CustomMessagesSending) return;

    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    // Set before the first await so a second tap is ignored immediately.
    setState(() => _isDialogOpen = true);
    final confirmed = await showSendAnnouncementConfirmDialog(context);
    if (!mounted) return;
    setState(() => _isDialogOpen = false);
    if (!confirmed) return;

    cubit.send(_subjectController.text, _messageController.text);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CustomMessagesCubit, CustomMessagesState>(
      listener: (context, state) {
        if (state is CustomMessagesSuccess) {
          AppToast.success(state.message, title: _toastTitle, context: context);
          _resetForm();
        } else if (state is CustomMessagesFailure) {
          AppToast.error(state.message, title: _toastTitle, context: context);
        }
      },
      builder: (context, state) {
        final isSending = state is CustomMessagesSending;

        return ColoredBox(
          color: AppColors.screenBg,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final horizontalPadding = constraints.maxWidth < 600 ? 16.0 : 24.0;
              final isNarrow = constraints.maxWidth < 980;

              final formAndButton = Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  CustomMessagesFormCard(
                    formKey: _formKey,
                    subjectController: _subjectController,
                    messageController: _messageController,
                    enabled: !isSending,
                  ),
                  const SizedBox(height: 16),
                  _SendAnnouncementButton(
                    isSending: isSending,
                    isLocked: isSending || _isDialogOpen,
                    onPressed: _handleSend,
                  ),
                ],
              );

              final result = _buildResult(state);

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      horizontalPadding,
                      20,
                      horizontalPadding,
                      16,
                    ),
                    child: _BreadcrumbHeader(
                      onBack: isSending ? null : _handleBack,
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(
                        horizontalPadding,
                        0,
                        horizontalPadding,
                        24,
                      ),
                      child: isNarrow
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                formAndButton,
                                if (result != null) ...[
                                  const SizedBox(height: 16),
                                  result,
                                ],
                              ],
                            )
                          : Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(flex: 7, child: formAndButton),
                                const SizedBox(width: 16),
                                Expanded(
                                  flex: 4,
                                  child: result ?? const SizedBox.shrink(),
                                ),
                              ],
                            ),
                    ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  /// Summary after a successful send; none while sending or after a failure.
  Widget? _buildResult(CustomMessagesState state) {
    if (state is! CustomMessagesSuccess) return null;
    final summary = state.summary;
    if (summary == null) return const AnnouncementSummaryUnavailableNote();
    return AnnouncementSummaryCard(summary: summary);
  }
}

class _SendAnnouncementButton extends StatelessWidget {
  const _SendAnnouncementButton({
    required this.isSending,
    required this.isLocked,
    required this.onPressed,
  });

  final bool isSending;
  final bool isLocked;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 46,
      child: ElevatedButton(
        key: const ValueKey('custom_messages_send_button'),
        onPressed: isLocked ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.accent,
          foregroundColor: AppColors.white,
          disabledBackgroundColor: AppColors.accent.withValues(alpha: 0.6),
          disabledForegroundColor: AppColors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        child: isSending
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.white,
                ),
              )
            : Text(
                'Send Announcement',
                style: TextStyle(fontSize: 11.sp, fontWeight: FontWeight.w600),
              ),
      ),
    );
  }
}

class _BreadcrumbHeader extends StatelessWidget {
  const _BreadcrumbHeader({required this.onBack});

  /// Null disables "Back to Settings" (while sending).
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final enabled = onBack != null;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 560;

        final breadcrumbAndTitle = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'Settings',
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w400,
                    color: AppColors.textMuted,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Text(
                    '>',
                    style: TextStyle(
                      fontSize: 10.sp,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
                Text(
                  'Custom Messages',
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w500,
                    color: AppColors.accent,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'Custom Messages',
              style: TextStyle(
                fontSize: 14.sp,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Send an announcement to all active investors',
              style: TextStyle(
                fontSize: 10.5.sp,
                fontWeight: FontWeight.w400,
                color: AppColors.textMuted,
              ),
            ),
          ],
        );

        final foreground = enabled ? AppColors.textPrimary : AppColors.hint;
        final backButton = Material(
          color: AppColors.newBorder,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            onTap: onBack,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.arrow_back, size: 18, color: foreground),
                  const SizedBox(width: 8),
                  Text(
                    'Back to Settings',
                    style: TextStyle(
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w500,
                      color: foreground,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

        if (isCompact) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [breadcrumbAndTitle, const SizedBox(height: 12), backButton],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [Expanded(child: breadcrumbAndTitle), backButton],
        );
      },
    );
  }
}
