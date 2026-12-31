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

  // Audit Logs (Super Admin Compliance)
  static const String auditLogs = '/audit';

  // Dashboard & Analytics
  static const String dashboardOverview = '/dashboard/overview';
  static const String dashboardSalesAnalytics = '/dashboard/analytics/sales';

  // Banner Management
  static const String banners = '/banners';
  static const String activeBanners = '/banners/active';
  static String banner(int id) => '/banners/$id';
  static String bannerStatus(int id) => '/banners/$id/status';
  static const String bannerReorder = '/banners/reorder';

  // Category Management
  static const String categories = '/categories';
  static const String categoryTree = '/categories/tree';
  static String category(int id) => '/categories/$id';
  static String categoryBySlug(String slug) => '/categories/slug/$slug';
  static String categoryStatus(int id) => '/categories/$id/status';

  // Product Catalog
  static const String products = '/products';
  static String product(int id) => '/products/$id';
  static String productDependencies(int id) => '/products/$id/dependencies';
  static String productPermanentDelete(int id) => '/products/$id/permanent';
  static String productBySlug(String slug) => '/products/slug/$slug';
  static String productBySku(String sku) => '/products/sku/$sku';
  static String productStatus(int id) => '/products/$id/status';
  static const String productBulkStatus = '/products/bulk-status';

  // Inventory Management
  static const String inventoryAdjust = '/inventory/adjust';
  static const String inventoryHistory = '/inventory/history';
  static const String inventoryLowStock = '/inventory/low-stock';

  // Traceability Management
  static const String traceabilityOverview = '/traceability/overview';
  static const String traceabilityLots = '/traceability/lots';
  static String traceabilityLot(int id) => '/traceability/lots/$id';
  static String traceabilityLotStages(int id) => '/traceability/lots/$id/stages';

  // Customer Management
  static const String customers = '/customers';
  static String customer(int id) => '/customers/$id';
  static String customerStatus(int id) => '/customers/$id/status';
  static String customerAddresses(int id) => '/customers/$id/addresses';
  static String customerAddress(int addressId) => '/customers/addresses/$addressId';

  // Order Management
  static const String orders = '/orders';
  static String order(int id) => '/orders/$id';
  static String orderByNumber(String number) => '/orders/number/$number';
  static String ordersByCustomer(int customerId) => '/orders/customer/$customerId';
  static String orderStatus(int id) => '/orders/$id/status';
  static String cancelOrder(int id) => '/orders/$id/cancel';

  // Payment Management (Razorpay)
  static const String payments = '/payments';
  static const String createPaymentOrder = '/payments/create-order';
  static const String verifyPayment = '/payments/verify';
  static String payment(int id) => '/payments/$id';
  static String reverifyPayment(int id) => '/payments/$id/reverify';
  static String paymentsForOrder(int orderId) => '/payments/order/$orderId';

  // Refund Management
  static const String refunds = '/refunds';
  static String refund(int id) => '/refunds/$id';
  static String refundsForOrder(int orderId) => '/refunds/order/$orderId';

  // Delivery & Tracking
  static const String delivery = '/delivery';
  static const String assignDelivery = '/delivery/assign';
  static String deliveryById(int id) => '/delivery/$id';
  static String deliveryByOrder(int orderId) => '/delivery/order/$orderId';
  static String deliveryByTracking(String tracking) => '/delivery/tracking/$tracking';
  static String deliveryStatus(int id) => '/delivery/$id/status';
  static String deliveryReassign(int id) => '/delivery/$id/reassign';

  // Delivery Personnel
  static const String deliveryPersonnel = '/delivery/personnel';
  static const String deliveryPersonnelActive = '/delivery/personnel/active';
  static String deliveryPerson(int id) => '/delivery/personnel/$id';
  static String deliveryPersonStatus(int id) => '/delivery/personnel/$id/status';

  // Storage / Uploads
  static const String fileUpload = '/storage/upload';

  // Notification Management
  static const String notificationsOverview = '/notifications/overview';
  static const String notificationAlerts = '/notifications/alerts';
  static String notificationAlertRead(String key) =>
      '/notifications/alerts/${Uri.encodeComponent(key)}/read';
  static const String notificationAlertsReadAll = '/notifications/alerts/read-all';
  static const String notificationBroadcasts = '/notifications/broadcasts';
  static String notificationBroadcast(int id) => '/notifications/broadcasts/$id';
  static String notificationBroadcastSend(int id) =>
      '/notifications/broadcasts/$id/send';
  static String notificationBroadcastLogs(int id) =>
      '/notifications/broadcasts/$id/logs';
  static String notificationBroadcastRetryFailed(int id) =>
      '/notifications/broadcasts/$id/retry-failed';
  static String notificationLogRetry(int logId) =>
      '/notifications/logs/$logId/retry';
  static const String notificationTriggers = '/notifications/triggers';
  static const String notificationTriggersBatch = '/notifications/triggers/batch';
  static String notificationTrigger(int id) => '/notifications/triggers/$id';
  static String notificationTriggerStatus(int id) =>
      '/notifications/triggers/$id/status';

  // Customer Portal Endpoints
  static const String customerRegister = '/customer/auth/register';
  static const String customerNotificationBroadcasts =
      '/customer/notifications/broadcasts';
  static const String customerLogin = '/customer/auth/login';
  static const String customerForgotPassword = '/customer/auth/forgot-password';
  static const String customerResetPassword = '/customer/auth/reset-password';
  static const String customerProfile = '/customer/profile';
  static const String customerMyAddresses = '/customer/addresses';
  static String customerMyAddressById(int id) => '/customer/addresses/$id';
  static const String customerCart = '/customer/cart';
  static const String customerCartItems = '/customer/cart/items';
  static String customerCartItem(int id) => '/customer/cart/items/$id';
  static const String customerOrders = '/customer/orders';
  static String customerOrder(int id) => '/customer/orders/$id';
  static const String customerTraceabilityPassport = '/customer/traceability/passport';
  static const String customerRazorpayOrder = '/customer/payments/razorpay/order';
  static const String customerRazorpayVerify = '/customer/payments/razorpay/verify';
}
