import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:maribel_wellness_centre_application/admin/pending_requests/cubit/pending_requests_cubit.dart';
import 'package:maribel_wellness_centre_application/admin/pending_requests/model/pending_request_model.dart';
import 'package:maribel_wellness_centre_application/admin/pending_requests/screens/review_request/widgets/reject_payment_request_dialog.dart';
import 'package:maribel_wellness_centre_application/admin/pending_requests/screens/review_request/widgets/review_request_details_section.dart';
import 'package:maribel_wellness_centre_application/admin/pending_requests/screens/review_request/widgets/review_request_header.dart';
import 'package:maribel_wellness_centre_application/admin/user_management/widgets/user_management_confirm_dialog.dart';
import 'package:maribel_wellness_centre_application/core/constants/app_colors.dart';
import 'package:maribel_wellness_centre_application/core/utils/app_toast.dart';
import 'package:sizer/sizer.dart';

class ReviewRequestScreen extends StatefulWidget {
  const ReviewRequestScreen({
    super.key,
    required this.requestId,
    required this.onBack,
    required this.canReview,
  });

  final String requestId;
  final VoidCallback onBack;

  /// False for view-only access (no review rights): details only, no approve/reject.
  final bool canReview;

  @override
  State<ReviewRequestScreen> createState() => _ReviewRequestScreenState();
}

class _ReviewRequestScreenState extends State<ReviewRequestScreen> {
  /// True only while an Approve call is in flight (drives the receipt message).
  bool _isApproving = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final state = context.read<PendingRequestsCubit>().state;
      final request = _requestFrom(state);
      if (request == null || request.userId <= 0) return;
      context.read<PendingRequestsCubit>().fetchInvestorDetails(request.userId);
    });
  }

  PendingRequestModel? _requestFrom(PendingRequestsState state) {
    if (state is! PendingRequestsSuccess) return null;
    for (final request in state.requests) {
      if (request.id == widget.requestId) return request;
    }
    return null;
  }

  void _handleBack() {
    context.read<PendingRequestsCubit>().clearInvestorDetails();
    widget.onBack();
  }

  Future<void> _accept(BuildContext context, PendingRequestModel request) async {
    if (!widget.canReview) return;
    final cubit = context.read<PendingRequestsCubit>();
    final current = cubit.state;
    if (current is PendingRequestsSuccess && current.isReviewSubmitting) {
      return;
    }

    final confirmed = await showUserManagementConfirmDialog(
      context: context,
      title: 'Approve request?',
      message:
          'Approve ${request.applicantName}\'s payment request for ${request.paymentMethod}?',
      confirmLabel: 'Approve',
      confirmColor: AppColors.green,
    );
    if (!confirmed || !context.mounted) return;

    // A double tap can open two confirm dialogs; do not start a second call.
    final latest = cubit.state;
    if (latest is PendingRequestsSuccess && latest.isReviewSubmitting) {
      return;
    }

    setState(() => _isApproving = true);
    try {
      await cubit.reviewPaymentRequest(
        requestId: int.tryParse(request.id) ?? 0,
        status: 'Approved',
      );
    } finally {
      if (mounted) setState(() => _isApproving = false);
    }
  }

  Future<void> _reject(BuildContext context, PendingRequestModel request) async {
    if (!widget.canReview) return;
    final cubit = context.read<PendingRequestsCubit>();
    final current = cubit.state;
    if (current is PendingRequestsSuccess && current.isReviewSubmitting) {
      return;
    }

    final remarks = await showRejectPaymentRequestDialog(
      context: context,
      applicantName: request.applicantName,
    );
    if (remarks == null || !context.mounted) return;

    await cubit.reviewPaymentRequest(
      requestId: int.tryParse(request.id) ?? 0,
      status: 'Rejected',
      remarks: remarks,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.screenBg,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final horizontalPadding =
              constraints.maxWidth < 600 ? 16.0 : 24.0;

          return BlocConsumer<PendingRequestsCubit, PendingRequestsState>(
            listenWhen: (previous, current) {
              if (current is! PendingRequestsSuccess) return false;
              if (current.reviewFeedback == null) return false;
              if (previous is! PendingRequestsSuccess) return true;
              return previous.reviewFeedback != current.reviewFeedback;
            },
            listener: (context, state) {
              if (state is! PendingRequestsSuccess) return;
              final feedback = state.reviewFeedback;
              if (feedback == null) return;

              if (feedback.isSuccess) {
                AppToast.success(
                  feedback.message,
                  title: feedback.status == PendingRequestStatus.rejected
                      ? 'Rejected'
                      : 'Approved',
                  context: context,
                );
                context.read<PendingRequestsCubit>().clearReviewFeedback();
                _handleBack();
              } else {
                AppToast.error(
                  feedback.message,
                  title: 'Unable to update request',
                  context: context,
                );
                context.read<PendingRequestsCubit>().clearReviewFeedback();
              }
            },
            builder: (context, state) {
              final request = _requestFrom(state);
              final success =
                  state is PendingRequestsSuccess ? state : null;
              final isReviewSubmitting = success?.isReviewSubmitting ?? false;

              if (request == null) {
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
                      child: ReviewRequestHeader(
                        title: 'Request not found',
                        subtitle:
                            'This payment request is no longer available',
                        onBack: _handleBack,
                      ),
                    ),
                  ],
                );
              }

              return Stack(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          horizontalPadding,
                          20,
                          horizontalPadding,
                          16,
                        ),
                        child: ReviewRequestHeader.forRequest(
                          request: request,
                          onBack: isReviewSubmitting ? () {} : _handleBack,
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
                          child: ReviewRequestDetailsSection(
                            request: request,
                            investorDetails: success?.investorDetails,
                            isInvestorDetailsLoading:
                                success?.isInvestorDetailsLoading ?? false,
                            investorDetailsError:
                                success?.investorDetailsError,
                            isReviewSubmitting: isReviewSubmitting,
                            onRetryInvestorDetails: request.userId > 0 &&
                                    !isReviewSubmitting
                                ? () => context
                                    .read<PendingRequestsCubit>()
                                    .fetchInvestorDetails(request.userId)
                                : null,
                            onAccept: widget.canReview &&
                                    request.isAwaitingReview
                                ? () => _accept(context, request)
                                : null,
                            onReject: widget.canReview &&
                                    request.isAwaitingReview
                                ? () => _reject(context, request)
                                : null,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (isReviewSubmitting)
                    Positioned.fill(
                      child: _ReviewSubmittingOverlay(
                        showReceiptMessage: _isApproving,
                      ),
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

/// Full-screen loading overlay (opaque to taps, so duplicate clicks stay
/// blocked). Shows the receipt message under the spinner for Approve only.
class _ReviewSubmittingOverlay extends StatelessWidget {
  const _ReviewSubmittingOverlay({required this.showReceiptMessage});

  static const String receiptMessage =
      'Please wait... Sending email receipt and app receipt.';

  final bool showReceiptMessage;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0x66FFFFFF),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(
                width: 36,
                height: 36,
                child: CircularProgressIndicator(
                  strokeWidth: 2.8,
                  color: AppColors.accent,
                ),
              ),
              if (showReceiptMessage) ...[
                const SizedBox(height: 16),
                Text(
                  receiptMessage,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
