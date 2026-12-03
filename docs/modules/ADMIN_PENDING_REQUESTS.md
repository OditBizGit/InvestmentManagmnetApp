# Admin Pending Requests

Source: `lib/admin/pending_requests/` (working-tree state; `pending_requests_screen.dart` modified in git).

## Purpose
Marketing-side review queue for investor payment requests (submitted by staff), with approve / reject (reject needs remarks), a detail view with investor KYC/bank/nominee info, and a "Terminated Investor" tab that reviews investor block (termination) requests via the user_management module.

## Files
| Path | Class | Role |
|---|---|---|
| screens/pending_requests/pending_requests_screen.dart | `PendingRequestsScreen`, `_PendingRequestsView(State)`, `_PendingRequestsAccessDenied`, `_RefreshButton` | Entry screen, providers, permission gate, 1-min silent refresh |
| screens/pending_requests/widgets/pending_requests_overview_section.dart | `PendingRequestsOverviewSection` | Total / Pending / Approved / Rejected cards + refresh |
| screens/pending_requests/widgets/pending_requests_list_section.dart | `PendingRequestsListSection` | Filter tabs, search, list, empty/error/loading |
| screens/pending_requests/widgets/pending_request_card.dart | `PendingRequestCard` (+ wide/compact layouts) | One request row with Review action |
| screens/pending_requests/widgets/terminated_investors_section.dart | `TerminatedInvestorsSection`, `_TerminatedInvestorCard` | Block-request list with Approve/Reject (uses `ManageUsersCubit`) |
| screens/review_request/review_request_screen.dart | `ReviewRequestScreen` | Detail + decision screen |
| screens/review_request/widgets/review_request_header.dart | `ReviewRequestHeader` | Back/title |
| screens/review_request/widgets/review_request_details_section.dart | `ReviewRequestDetailsSection` + private cards | Payment summary, personal, KYC, bank, nominees |
| screens/review_request/widgets/kyc_image_preview_dialog.dart | KYC image dialog | Enlarged Aadhaar/PAN images (Front or Back) |
| screens/review_request/widgets/reject_payment_request_dialog.dart | `showRejectPaymentRequestDialog` | Remarks dialog |
| cubit/pending_requests_cubit.dart, pending_requests_state.dart | `PendingRequestsCubit`, `PendingRequestsState` (sealed) | State |
| repository/pending_request_repository.dart | `PaymentRequestRepository` | 2 API calls |
| model/payment_request_model.dart | `PaymentRequestModel`, `PaymentRequestResponseModel`, `PaymentRequestDataModel` | List request/response |
| model/pending_request_model.dart | `PendingRequestModel`, `PendingRequestStatus`, `PendingRequestsListFilter`, `PendingRequestNominee`, `PendingRequestsOverviewStats` | UI model |
| model/review_payment_model.dart | `AcceptOrRejectPaymentRequestModel`, `...ResponseModel`, `...DataModel` | Review request/response |

## Screens & widgets
- `PendingRequestsScreen(isActive)`: if `!AdminNavPermissions.canAccessPendingRequests(role)` (MarketingManager or SuperAdmin) shows access denied. Else provides `PaymentRequestRepository`, `ManageUsersRepository`, `PendingRequestsCubit(repository, paymentRepository: getIt<InvestorPaymentRepository>())` and `ManageUsersCubit`.
- View loads on first activation and each re-activation; `Timer.periodic` every 1 minute calls `loadRequests(silent: true)` only while active, no request selected, and no refresh in flight.
- Selecting a request (`_selectedRequestId`) swaps the body to `ReviewRequestScreen(requestId, onBack)` (no route push).
- List section filters: All, Pending, Approved, Rejected, Terminated Investor. Search (name, investor code/request ID, email, phone, allocation/narration, payment method; client-side). Terminated tab shows `TerminatedInvestorsSection` and triggers `ManageUsersCubit.fetchBlockRequests()`; its search covers name, code, email, phone, requested-by name, remarks.
- Review screen: on init fetches investor details by `userId`; shows payment summary (Approve/Reject buttons only if request is awaiting review), personal & request info, KYC documents (Front and Back thumbnails open the preview dialog; see KYC images below), bank details, nominees (from investor details). Approve shows confirm dialog ("Approve request?"); Reject shows remarks dialog (required, at least 3 chars). Success/failure toasts then `clearReviewFeedback()`.
- Approve loading message: `ReviewRequestScreen` keeps a local `_isApproving` flag (set after the confirm dialog and a re-check of `isReviewSubmitting`, reset in `finally` if still mounted). The private `_ReviewSubmittingOverlay` (opaque to taps) shows the spinner and, only when `isReviewSubmitting && _isApproving`, the text "Please wait... Sending email receipt and app receipt.". Reason: the backend `ReviewPaymentRequest` call, for Approved only, sends the "Payment Received" push notification, builds the PDF receipt and emails it before responding; Reject sends no receipt, so Reject shows the spinner only. Tests: `test/admin/pending_requests/review_request_receipt_message_test.dart` (R1-R11).
- Terminated tab: per-card Approve/Reject (enabled only for pending-review items and when no review in progress); calls `ManageUsersCubit.reviewBlockRequest(requestId, status: 'Approved'|'Rejected')` and toasts result. No remarks captured on this tab.

## Cubit / state
States: `PendingRequestsInitial`, `PendingRequestsLoading{statusFilter}`, `PendingRequestsSuccess{requests, overview, statusFilter, isListLoading, investorDetails, isInvestorDetailsLoading, investorDetailsError, isReviewSubmitting, reviewFeedback}`, `PendingRequestsFailure{message, statusFilter, overview}`; `PendingRequestReviewFeedback{isSuccess, message, status}`.
Methods:
- `loadRequests({statusFilter, silent})`: cancels previous `CancelToken`; if filter is `terminatedInvestor` emits empty `Success` (no API call). Non-silent -> `Loading` (or `isListLoading` on Success). Calls repo with `statusFilter.apiStatus` (label: All/Pending/Approved/Rejected); maps `PaymentRequestDataModel` -> `PendingRequestModel.fromPaymentRequest`; overview recomputed from list only when filter is All, otherwise previous overview kept (unless empty). Silent failure with existing Success is ignored.
- `fetchInvestorDetails(userId)`: requires Success and userId > 0; calls `InvestorPaymentRepository.getInvestorDetails(userId:)` (funding module); success judged by `status || code==200 || message contains 'success'`; sets `investorDetails` or `investorDetailsError`.
- `clearInvestorDetails()`, `clearReviewFeedback()`.
- `reviewPaymentRequest({requestId, status, remarks})`: guarded by `isReviewSubmitting`; POST; on success updates that request's status locally (no refetch), recomputes overview if filter All, sets feedback (server message or default "Payment request approved/rejected successfully"); on error feedback with `ApiErrorMessage`.
- `close()` cancels tokens.

## Repository (`PaymentRequestRepository(dio)`)
| Method | HTTP | Constant -> path | Request | Response |
|---|---|---|---|---|
| `getPaymentRequests({status='All'})` | GET | `ApiEndpoints.getPaymentRequests` -> /api/Investor/GetPaymentRequests | query `status` | `PaymentRequestResponseModel` (throws `Exception(message)` if `status` false) |
| `acceptOrRejectPaymentRequest({requestId,status,remarks})` | POST | `acceptOrRejectPaymentRequest` -> /api/Investor/ReviewPaymentRequest | JSON `{requestId, status, remarks}` | `AcceptOrRejectPaymentResponseModel` (throws if `status` false) |
KYC images (read-only): investor details (`InvestorDetailsModel` in funding&payments) carry front (`aadhaarPhoto`, `panCardPhoto`) and back (`aadhaarBackPhoto`, `panCardBackPhoto`, URL getters `aadhaarBackPhotoUrl`/`panCardBackPhotoUrl`) paths per investor and per nominee (`nomineeAadhaarBackPhoto`, `nomineePanCardBackPhoto`); old responses without back keys parse with empty backs. The PAN card and Aadhaar cards show `PAN Front`/`PAN Back` and `Aadhaar Front`/`Aadhaar Back` tiles only for sides that exist (an old single image is Front); with no image at all the existing placeholder box is kept. Each nominee card shows the same Front/Back thumbnails, two per row. `PendingRequestNominee`/`PendingRequestModel` gained `aadhaarBackPhotoUrl`/`panBackPhotoUrl`.

Related (other modules): `InvestorPaymentRepository.getInvestorDetails` (see ADMIN_FUNDING_PAYMENTS.md); `ManageUsersRepository` block requests: `ApiEndpoints.getBlockRequests` (/api/Investor/GetBlockRequests) and `reviewBlockRequest` (/api/Investor/ReviewBlockRequest) - documented under user_management.

## Models
- `PaymentRequestResponseModel`: status, message, data[], code.
- `PaymentRequestDataModel` keys: requestId, userId, investorCode, fullName, email, phoneNumber, paidAmount, narration, paymentMethod, isFullSettlement, discountAmount, remarks, medicalAllowance (parsed via tryParse, default 0.0), status, requestedDate, requestedBy, requestedByName, reviewedBy, reviewedByName, reviewedDate, reviewRemarks, paymentEntryNo, staffName (investor's current staff, comma-joined, e.g. "Asha, Ravi"; missing/null parses to `''`). fromJson only; numeric casts `as num?`.
- `PendingRequestModel.staffName` (default `''`) is mapped trimmed from `PaymentRequestDataModel.staffName` and kept by `copyWith`. `PendingRequestCard` shows it as a third line under email/phone in the applicant block (icon `ImageConstants.username`, "—" when empty), in both wide and compact layouts; the list search also matches it. Backend: `Api_InvestorManage` Action 18 returns `StaffName` via `OUTER APPLY` + `STRING_AGG` over `InvestorStaffAllocation` (primary staff first), falling back to `UserRegistration.AssignedStaffId` when the investor has no allocation rows.
- `PendingRequestModel.fromPaymentRequest`: id = requestId string; `requestId` field = investorCode or "REQ-<id>"; allocation = narration, else payment method, else "Payment request"; applicantName default "Unknown"; amount = amountPayingNow = paidAmount; isFullSettlement, discountAmount from API; submittedAt default now; status via `PendingRequestStatusX.fromApi` (approved/rejected, anything else pending). Computed: `pendingAmount` (amount - amountPayingNow, min 0), `initials`, `statusLabel`. Card shows Full Settlement as `true`/`false` and Discount as the amount (including 0).
- Optional detail fields (dateOfBirth, address, KYC, bank, nominees) exist on `PendingRequestModel` but are not populated by `fromPaymentRequest`; the detail screen uses `InvestorDetailsModel` instead.
- `AcceptOrRejectPaymentRequestModel.toJson`: requestId, status, remarks. Response data: userId, investorCode, fullName, totalInvestmentAmount, totalPaidAmount, remainingAmount, paidAmount, paymentMethod, requestId, status, entryNo.

## Business rules
- Role: MarketingManager and SuperAdmin (both can review since 2026-12-03, P2) reach this screen (`canAccessPendingRequests`); Admin and FinancialManager do not. `PendingRequestsScreen` computes `canReview = AdminNavPermissions.canReviewPendingRequests(role)` (MarketingManager or SuperAdmin) and passes a required `canReview` to the overview section (review subtitle; the "View investor payment requests" wording now only applies when `canReview` is false), list section, `PendingRequestCard` (button "Review request" only when `canReview` and awaiting review, otherwise "View request"), `ReviewRequestScreen` (accept/reject callbacks null and `_accept`/`_reject` return early when `!canReview`) and `TerminatedInvestorsSection` (approve/reject callbacks null and handlers return early when `!canReview`). SuperAdmin sees the Terminated Investor tab with approve/reject enabled (PM 2026-12-03; it was read-only under G2). The API stays the real control: per the PM, SuperAdmin API authorization is implemented; on the local backend branch `feature/high-priority-reports` `ReviewPaymentRequest` and `ReviewBlockRequest` were still MarketingManager-only (unverified there, P7); a 403 shows the existing error message.
- Reject requires remark (non-empty, >= 3 chars); approve sends empty remarks after confirmation.
- Only requests in Pending status show decision buttons.
- Overview counts reflect the full list only when last fetched with the All filter.
- Silent refresh paused while a request detail is open.

## User workflow
1. Marketing Manager logs in -> Pending Requests tab is default.
2. List loads (All); optionally filter tab / search.
3. Click Review on a pending request -> detail screen loads investor details.
4. Approve (confirm) or Reject (remarks) -> toast; status updated in list.
5. Back to list. "Terminated Investor" tab handles block requests the same way without remarks.

```mermaid
flowchart TD
  A[Open tab] --> B[loadRequests All]
  B --> C[List + overview]
  C -->|Review| D[ReviewRequestScreen]
  D --> E[fetchInvestorDetails userId]
  D -->|Approve confirm| F[POST ReviewPaymentRequest Approved]
  D -->|Reject + remarks >=3| G[POST ReviewPaymentRequest Rejected]
  F --> H[Local status update + toast]
  G --> H
  H --> C
  C -->|Terminated Investor tab| T[ManageUsersCubit block requests approve/reject]
```

## Navigation
In: drawer "Pending Requests". Out: in-place detail screen and back. No named routes.

## Dependencies
funding&payments (`InvestorPaymentRepository`, `InvestorDetailsModel`), user_management (`ManageUsersCubit/Repository`, `InvestorBlockRequestModel`, `UserManagementSectionHeader`, confirm dialog), navigation (`AdminNavPermissions`), core (`ApiErrorMessage`, `AppToast`, `LocalStorage`, `getIt`).

## Unclear
- Whether approve on a payment request creates the payment entry server-side (response has `entryNo`) - Unclear - needs human clarification.
- `isFullSettlement` and `discountAmount` are shown on the pending request card; whether they (plus `medicalAllowance`, `remarks`) appear on the review detail screen was not confirmed - Unclear.
- Terminated-investor approval semantics (what block/terminate does to the investor) live in user_management - Unclear here.
