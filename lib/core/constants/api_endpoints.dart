class ApiEndpoints {
  ApiEndpoints._();

  // Authentication & Profile
  static const String login = '/auth/login';
  static const String refresh = '/auth/refresh';
  static const String logout = '/auth/logout';
  static const String me = '/auth/me';
  static const String changePassword = '/auth/change-password';
  static const String forgotPassword = '/auth/forgot-password';
  static const String resetPassword = '/auth/reset-password';

  // Super Admin Staff Management
  static const String adminUsers = '/admin/users';
  static String adminUser(int id) => '/admin/users/$id';
  static String adminUserStatus(int id) => '/admin/users/$id/status';
  static const String adminRoles = '/admin/users/roles';

  // Dashboard & Metrics
  static const String dashboardMetrics = '/dashboard/metrics';
  static const String dashboardSalesOverview = '/dashboard/sales-overview';
  static const String dashboardRecentOrders = '/dashboard/recent-orders';

  // Banner Management
  static const String banners = '/banners';
  static String banner(int id) => '/banners/$id';
  static String bannerStatus(int id) => '/banners/$id/status';
  static const String bannerReorder = '/banners/reorder';

  // Category Management
  static const String categories = '/categories';
  static String category(int id) => '/categories/$id';
  static String categoryStatus(int id) => '/categories/$id/status';

  // Product Management
  static const String products = '/products';
  static String product(int id) => '/products/$id';
  static String productStatus(int id) => '/products/$id/status';
  static String productInventory(int id) => '/products/$id/inventory';

  // Customer Management
  static const String customers = '/customers';
  static String customer(int id) => '/customers/$id';
  static String customerStatus(int id) => '/customers/$id/status';
  static String customerOrders(int id) => '/customers/$id/orders';

  // Order Management
  static const String orders = '/orders';
  static String order(int id) => '/orders/$id';
  static String orderStatus(int id) => '/orders/$id/status';
  static String cancelOrder(int id) => '/orders/$id/cancel';
  static String orderInvoice(int id) => '/orders/$id/invoice';
  static String orderTimeline(int id) => '/orders/$id/timeline';

  // Payment Management (Razorpay)
  static const String payments = '/payments';
  static String payment(int id) => '/payments/$id';
  static String paymentTransactions(int id) => '/payments/$id/transactions';
  static const String paymentReconciliation = '/payments/reconciliation';

  // Refund Management
  static const String refunds = '/refunds';
  static String refundEligibility(int orderId) => '/refunds/eligibility/$orderId';

  // Delivery Management
  static const String deliveries = '/deliveries';
  static String delivery(int id) => '/deliveries/$id';
  static String assignDelivery(int id) => '/deliveries/$id/assign';
  static String deliveryStatus(int id) => '/deliveries/$id/status';
  static const String deliveryPersonnel = '/deliveries/personnel';

  // Settings & Meta
  static const String settingsBusiness = '/settings/business';
  static const String settingsGateway = '/settings/gateway-status';

  // File Upload
  static const String fileUpload = '/uploads/file';
}
