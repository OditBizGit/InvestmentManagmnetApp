class ApiEndpoints {

  static const String login = "/api/User/Login";
  static const String refreshToken = "/api/User/RefreshToken";
  static const String logout = "/api/User/Logout";
  static const String investorsList = "/api/Investor/GetInvestors";
  static const String investorsAllList = "/api/Investor/GetAllInvestors";
  static const String registerInvestor = "/api/Investor/RegisterInvestor";
  static const String updateInvestor = "/api/Investor/UpdateInvestor";
  static const String investorTypes = "/api/Investor/GetInvestorTypes";
  static const String addInvestorPayment = "/api/Investor/AddInvestorPayment";
  static const String investorDetails = "/api/Investor/InvestorDetails/";
  static const String transactionHistory = "/api/Investor/AllInvestorTransactionHistory";
  static const String workProgressDetails = "/api/Project/WorkProgressDetails";
  static const String getBanners = "/api/Project/GetBanners";
  static const String registerComplaint = "/api/Investor/RegisterComplaint";
  static const String getMyComplaints = "/api/Investor/GetMyComplaints";
  static const String workProgressGraph = "/api/Project/WorkProgressGraph";
  static const String getWorkUpdates = "/api/Project/GetWorkUpdates";
  static const String registerDevice = "/api/Notification/RegisterDevice";
  static const String getMyNotifications = "/api/Notification/GetMyNotifications";
  static const String getUnreadCount = "/api/Notification/GetUnreadCount";
  static const String markAsRead = "/api/Notification/MarkAsRead/";
  static const String markAllAsRead = "/api/Notification/MarkAllAsRead";

  static const String topInvestors = "/api/Investor/GetTopInvestors";
  static const String investorTransactionHistory = "/api/Investor/InvestorTransactionHistory/";
  static const String createProject = "/api/Project/CreateProject";
  static const String getProject = "/api/Project/GetProjects";
  static const String addStage = "/api/Project/AddProjectStage";
  static const String stageList = "/api/Project/ProjectStageList";
  static const String addOrUpdatePhase = "/api/Project/AddOrUpdateProjectProgress";
  static const String workPhaseList = "/api/Project/WorkProgressDetails";
  static const String addBanner = "/api/Project/AddBanner";
  static const String getBanner = "/api/Project/GetBanners";
  static const String deleteBanner = "/api/Project/DeleteBanner";
  static const String userComplaints = "/api/Investor/GetComplaints";
  static const String viewComplaint = "/api/Investor/ViewComplaint";
  static const String solveComplaint = "/api/Investor/SolveComplaint";
  static const String createAdmin = "/api/User/CreateAdmin";
  static const String fundingPaymentOverview = "/api/Investor/FundingPaymentOverview";
  static const String investorTypeCount = "/api/Investor/InvestorTypeCount";
  static const String workUpdate = "/api/Project/AddWorkUpdate";
  static const String deleteWorkUpdate = "/api/Project/DeleteWorkUpdate/";
  static const String addWorkStatus = "/api/Project/AddWorkStatus";
  static const String getWorkStatus = "/api/Project/GetWorkStatus";
  static const String deleteWorkStatus = "/api/Project/DeleteWorkStatus/";
  static const String getDashboard = "/api/Dashboard/GetDashboard";


  static const String staffList = "/api/Staff/GetStaffList";
  static const String createStaff = "/api/Staff/CreateStaff";
  static const String getInvestorByStaff = "/api/Staff/GetInvestorsByStaff/{staffId}";
  static const String blockUser = "/api/Investor/UpdateInvestorStatus";
  static const String getBlockRequests = "/api/Investor/GetBlockRequests";
  static const String reviewBlockRequest = "/api/Investor/ReviewBlockRequest";
  static const String refundInvestor = "/api/Investor/RefundInvestor";
  static const String paymentStatusReport = "/api/Investor/PaymentStatusReport";
  static const String saveMOU = "/api/Investor/SaveInvestorMOU";
  static const String saveLLP = "/api/Investor/SaveInvestorLLP";
  static const String getInvestorsMOU = "/api/Investor/GetInvestorMOU/{investorId}";
  static const String getInvestorsLLP = "/api/Investor/GetInvestorLLP/{investorId}";
  static const String getAdmins = "/api/User/GetAdmins";
  static const String getPdfExcel = "/api/Investor/InvestorPaymentDetails";
  static const String getPaymentRequests = "/api/Investor/GetPaymentRequests";
  static const String acceptOrRejectPaymentRequest = "/api/Investor/ReviewPaymentRequest";
  static const String investorRatingDetails = "/api/Investor/InvestorRatingDetails";
  static const String saveInvestorRating = "/api/Investor/SaveInvestorStarRating";
  static const String addTopInvestor = "/api/Investor/AddTopInvestor";
  static const String removeTopInvestor = "/api/Investor/RemoveTopInvestor";
  static const String updateDueDates = "/api/Investor/UpdateInvestorInstallmentDueDate";
  static const String topInvestorButton = "/api/Settings/UpdateTopInvestorsInvestorVisibility";
  static const String getAllSettings = "/api/Settings/GetAllSettings";
  static const String getStaffReport = "/api/Staff/GetStaffReport";
  static const String getStaffReportByID = "/api/Staff/GetStaffReportDetails/{staffId}";
  static const String reportCollectionAging = "/api/Report/CollectionAging";
  static const String reportExpectedVsActual = "/api/Report/ExpectedVsActual";
  static const String reportExpectedVsActualDetails =
      "/api/Report/ExpectedVsActualDetails";
  static const String reportRefundTermination = "/api/Report/RefundTermination";
  static const String reportInvestorStatement =
      "/api/Report/InvestorStatement/{userId}";
  static const String monthlyPaymentList = "/api/Investor/PaymentVerificationList";
  static const String paymentVerificationHistory =
      '/api/Investor/PaymentVerificationHistory';
  static const String acceptOrRejectPaymentStatus = "/api/Investor/ReviewPaymentVerification";
  static const String sendAnnouncementToInvestors = "/api/Announcement/SendToInvestors";





}