import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

// Admin Imports
import 'package:kkvcotton_admin_frontend/common/components/admin_layout.dart';
import 'package:kkvcotton_admin_frontend/admin/features/admin_users/presentation/views/admin_users_view.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/presentation/providers/auth_provider.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/presentation/views/forgot_password_view.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/presentation/views/login_view.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/presentation/views/reset_password_view.dart';
import 'package:kkvcotton_admin_frontend/admin/features/banners/presentation/views/banner_form_view.dart';
import 'package:kkvcotton_admin_frontend/admin/features/banners/presentation/views/banners_view.dart';
import 'package:kkvcotton_admin_frontend/admin/features/categories/presentation/views/categories_view.dart'
    as admin_cat;
import 'package:kkvcotton_admin_frontend/admin/features/categories/presentation/views/category_form_view.dart';
import 'package:kkvcotton_admin_frontend/admin/features/customers/presentation/views/customer_detail_view.dart';
import 'package:kkvcotton_admin_frontend/admin/features/customers/presentation/views/customers_view.dart';
import 'package:kkvcotton_admin_frontend/admin/features/dashboard/presentation/views/dashboard_view.dart';
import 'package:kkvcotton_admin_frontend/admin/features/deliveries/presentation/views/deliveries_view.dart';
import 'package:kkvcotton_admin_frontend/admin/features/deliveries/presentation/views/delivery_detail_view.dart';
import 'package:kkvcotton_admin_frontend/admin/features/notifications/presentation/views/broadcast_delivery_logs_view.dart';
import 'package:kkvcotton_admin_frontend/admin/features/notifications/presentation/views/notification_form_view.dart';
import 'package:kkvcotton_admin_frontend/admin/features/notifications/presentation/views/notification_triggers_view.dart';
import 'package:kkvcotton_admin_frontend/admin/features/notifications/presentation/views/notifications_view.dart'
    as admin_notif;
import 'package:kkvcotton_admin_frontend/admin/features/notifications/presentation/views/trigger_form_view.dart';
import 'package:kkvcotton_admin_frontend/admin/features/notifications/presentation/views/trigger_template_edit_view.dart';
import 'package:kkvcotton_admin_frontend/admin/features/orders/presentation/views/order_detail_view.dart'
    as admin_ord;
import 'package:kkvcotton_admin_frontend/admin/features/orders/presentation/views/orders_view.dart';
import 'package:kkvcotton_admin_frontend/admin/features/payments/presentation/views/issue_refund_view.dart';
import 'package:kkvcotton_admin_frontend/admin/features/payments/presentation/views/payment_detail_view.dart';
import 'package:kkvcotton_admin_frontend/admin/features/payments/presentation/views/payments_view.dart';
import 'package:kkvcotton_admin_frontend/admin/features/products/presentation/views/product_form_view.dart';
import 'package:kkvcotton_admin_frontend/admin/features/products/presentation/views/product_restock_view.dart';
import 'package:kkvcotton_admin_frontend/admin/features/products/presentation/views/products_view.dart'
    as admin_prod;
import 'package:kkvcotton_admin_frontend/admin/features/settings/presentation/views/settings_view.dart'
    as admin_set;
import 'package:kkvcotton_admin_frontend/admin/features/traceability/presentation/views/lot_lifecycle_view.dart';
import 'package:kkvcotton_admin_frontend/admin/features/traceability/presentation/views/record_lifecycle_stage_view.dart';
import 'package:kkvcotton_admin_frontend/admin/features/traceability/presentation/views/register_cotton_lot_view.dart';
import 'package:kkvcotton_admin_frontend/admin/features/traceability/presentation/views/traceability_view.dart'
    as admin_trace;

// Customer Imports
import 'package:kkvcotton_admin_frontend/customer/features/home/presentation/views/customer_home_view.dart';
import 'package:kkvcotton_admin_frontend/customer/features/products/presentation/views/products_view.dart';
import 'package:kkvcotton_admin_frontend/customer/features/products/presentation/views/product_detail_view.dart';
import 'package:kkvcotton_admin_frontend/customer/features/categories/presentation/views/categories_view.dart';
import 'package:kkvcotton_admin_frontend/customer/features/search/presentation/views/search_view.dart';
import 'package:kkvcotton_admin_frontend/customer/features/cart/presentation/views/cart_view.dart';
import 'package:kkvcotton_admin_frontend/customer/features/wishlist/presentation/views/wishlist_view.dart';
import 'package:kkvcotton_admin_frontend/customer/features/checkout/presentation/views/checkout_view.dart';
import 'package:kkvcotton_admin_frontend/customer/features/checkout/presentation/views/payment_result_view.dart';
import 'package:kkvcotton_admin_frontend/customer/features/orders/presentation/views/my_orders_view.dart';
import 'package:kkvcotton_admin_frontend/customer/features/authentication/presentation/views/customer_login_view.dart';
import 'package:kkvcotton_admin_frontend/customer/features/authentication/presentation/views/customer_register_view.dart';
import 'package:kkvcotton_admin_frontend/customer/features/authentication/presentation/views/customer_forgot_password_view.dart';
import 'package:kkvcotton_admin_frontend/customer/features/authentication/presentation/views/customer_otp_reset_view.dart';
import 'package:kkvcotton_admin_frontend/customer/features/authentication/presentation/providers/customer_auth_provider.dart';
import 'package:kkvcotton_admin_frontend/customer/features/profile/presentation/views/customer_profile_view.dart';
import 'package:kkvcotton_admin_frontend/customer/features/addresses/presentation/views/address_form_view.dart';
import 'package:kkvcotton_admin_frontend/customer/features/addresses/presentation/views/customer_addresses_view.dart';
import 'package:kkvcotton_admin_frontend/customer/features/support/presentation/views/customer_support_view.dart';
import 'package:kkvcotton_admin_frontend/customer/features/traceability/presentation/views/traceability_view.dart';
import 'package:kkvcotton_admin_frontend/customer/features/traceability/presentation/views/traceability_stage_evidence_view.dart';
import 'package:kkvcotton_admin_frontend/customer/features/settings/presentation/views/customer_settings_view.dart';
import 'package:kkvcotton_admin_frontend/common/components/not_found_view.dart';
import 'package:kkvcotton_admin_frontend/customer/features/notifications/presentation/views/notifications_view.dart';

CustomTransitionPage<void> _buildSmoothPage(
  GoRouterState state,
  Widget child, {
  bool slide = false,
}) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: Duration(milliseconds: slide ? 240 : 180),
    reverseTransitionDuration: const Duration(milliseconds: 180),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      final fade = FadeTransition(opacity: curved, child: child);
      if (!slide) return fade;

      final offsetAnimation = Tween<Offset>(
        begin: const Offset(0.025, 0),
        end: Offset.zero,
      ).animate(curved);

      return SlideTransition(
        position: offsetAnimation,
        child: fade,
      );
    },
  );
}

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/',
    refreshListenable: _AuthListenable(ref),
    errorPageBuilder: (context, state) => _buildSmoothPage(
      state,
      NotFoundView(isAdminRoute: state.uri.path.startsWith('/admin')),
    ),
    redirect: (BuildContext context, GoRouterState state) {
      final authState = ref.read(authNotifierProvider);
      final location = state.uri.path;

      // Handle Admin Route Scoping & Security Isolation
      if (location.startsWith('/admin')) {
        // Entering /admin or /admin/ in URL path redirects directly to the admin panel login page
        if (location == '/admin' || location == '/admin/') {
          return '/admin/login';
        }

        final isAdminPublicRoute =
            location == '/admin/login' ||
            location == '/admin/forgot-password' ||
            location == '/admin/reset-password';

        // 1. If not authenticated as Admin, redirect to /admin/login
        if (!authState.isAuthenticated &&
            authState.status != AuthStatus.initial) {
          if (!isAdminPublicRoute) {
            return '/admin/login';
          }
          return null;
        }

        // 2. Super Admin role guard
        if (authState.isAuthenticated) {
          if (location.startsWith('/admin/admin-users') &&
              !authState.isSuperAdmin) {
            return '/admin/dashboard';
          }
        }
      }

      // Customer Protected Routes (Checkout requires login)
      if (location == '/checkout') {
        final customerAuth = ref.read(customerAuthProvider);
        if (!customerAuth.isAuthenticated) {
          return '/login?redirect=/checkout';
        }
      }

      // Customer routes remain independent and never redirect to admin
      return null;
    },
    routes: [
      // =======================================================================
      // 1. CUSTOMER STOREFRONT ROUTES (Root Scoped)
      // =======================================================================
      GoRoute(
        path: '/',
        pageBuilder: (context, state) =>
            _buildSmoothPage(state, const CustomerHomeView()),
      ),
      GoRoute(
        path: '/login',
        pageBuilder: (context, state) =>
            _buildSmoothPage(state, const CustomerLoginView()),
      ),
      GoRoute(
        path: '/register',
        pageBuilder: (context, state) =>
            _buildSmoothPage(state, const CustomerRegisterView()),
      ),
      GoRoute(
        path: '/forgot-password',
        pageBuilder: (context, state) {
          final identifier = state.uri.queryParameters['identifier'];
          return _buildSmoothPage(
            state,
            CustomerForgotPasswordView(initialIdentifier: identifier),
            slide: true,
          );
        },
      ),
      GoRoute(
        path: '/verify-otp',
        pageBuilder: (context, state) {
          final identifier = state.uri.queryParameters['identifier'] ?? '';
          final masked = state.uri.queryParameters['masked'];
          final devOtp = state.uri.queryParameters['devOtp'];
          return _buildSmoothPage(
            state,
            CustomerOtpResetView(
              identifier: identifier,
              maskedDestination: masked,
              devOtp: devOtp,
            ),
            slide: true,
          );
        },
      ),
      GoRoute(
        path: '/categories',
        pageBuilder: (context, state) =>
            _buildSmoothPage(state, const CategoriesView()),
        routes: [
          GoRoute(
            path: ':slug',
            pageBuilder: (context, state) {
              final slug = state.pathParameters['slug'];
              return _buildSmoothPage(
                state,
                ProductsView(initialCategorySlug: slug),
                slide: true,
              );
            },
          ),
        ],
      ),
      GoRoute(
        path: '/products',
        pageBuilder: (context, state) {
          final cat = state.uri.queryParameters['category'];
          final search =
              state.uri.queryParameters['search'] ??
              state.uri.queryParameters['q'];
          return _buildSmoothPage(
            state,
            ProductsView(initialCategorySlug: cat, initialSearch: search),
          );
        },
        routes: [
          GoRoute(
            path: ':slug',
            pageBuilder: (context, state) {
              final slug = state.pathParameters['slug'] ?? '';
              return _buildSmoothPage(
                state,
                ProductDetailView(slug: slug),
                slide: true,
              );
            },
          ),
        ],
      ),
      GoRoute(
        path: '/search',
        pageBuilder: (context, state) {
          final query = state.uri.queryParameters['q'];
          return _buildSmoothPage(state, SearchView(initialQuery: query));
        },
      ),
      GoRoute(
        path: '/cart',
        pageBuilder: (context, state) =>
            _buildSmoothPage(state, const CartView()),
      ),
      GoRoute(
        path: '/wishlist',
        pageBuilder: (context, state) =>
            _buildSmoothPage(state, const WishlistView()),
      ),
      GoRoute(
        path: '/checkout',
        pageBuilder: (context, state) =>
            _buildSmoothPage(state, const CheckoutView(), slide: true),
      ),
      GoRoute(
        path: '/payment/result',
        pageBuilder: (context, state) {
          final orderId =
              state.uri.queryParameters['orderId'] ?? 'KKV-ORD-2026';
          final status = state.uri.queryParameters['status'] ?? 'success';
          final method =
              state.uri.queryParameters['paymentMethod'] ?? 'RAZORPAY';
          final amount =
              double.tryParse(state.uri.queryParameters['amount'] ?? '');
          return _buildSmoothPage(
            state,
            PaymentResultView(
              orderId: orderId,
              status: status,
              paymentMethod: method,
              amount: amount,
            ),
            slide: true,
          );
        },
      ),
      GoRoute(
        path: '/my-orders',
        pageBuilder: (context, state) =>
            _buildSmoothPage(state, const MyOrdersView()),
        routes: [
          GoRoute(
            path: ':id',
            pageBuilder: (context, state) {
              final id = state.pathParameters['id'] ?? '';
              return _buildSmoothPage(
                state,
                OrderDetailView(orderId: id),
                slide: true,
              );
            },
            routes: [
              GoRoute(
                path: 'track',
                pageBuilder: (context, state) {
                  final id = state.pathParameters['id'] ?? '';
                  return _buildSmoothPage(
                    state,
                    OrderTrackingView(orderId: id),
                    slide: true,
                  );
                },
              ),
              GoRoute(
                path: 'return',
                pageBuilder: (context, state) {
                  final id = state.pathParameters['id'] ?? '';
                  return _buildSmoothPage(
                    state,
                    OrderReturnView(orderId: id),
                    slide: true,
                  );
                },
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/profile',
        pageBuilder: (context, state) =>
            _buildSmoothPage(state, const CustomerProfileView()),
      ),
      GoRoute(
        path: '/addresses',
        pageBuilder: (context, state) =>
            _buildSmoothPage(state, const CustomerAddressesView(), slide: true),
        routes: [
          GoRoute(
            path: 'new',
            pageBuilder: (context, state) =>
                _buildSmoothPage(state, const AddressFormView(), slide: true),
          ),
          GoRoute(
            path: ':id/edit',
            pageBuilder: (context, state) {
              final id = int.tryParse(state.pathParameters['id'] ?? '');
              return _buildSmoothPage(
                state,
                AddressFormView(addressId: id),
                slide: true,
              );
            },
          ),
        ],
      ),
      GoRoute(
        path: '/notifications',
        pageBuilder: (context, state) =>
            _buildSmoothPage(state, const NotificationsView()),
      ),
      GoRoute(
        path: '/support',
        pageBuilder: (context, state) =>
            _buildSmoothPage(state, const CustomerSupportView()),
      ),
      GoRoute(
        path: '/traceability',
        pageBuilder: (context, state) {
          final query = state.uri.queryParameters['q'];
          return _buildSmoothPage(state, TraceabilityView(initialQuery: query));
        },
        routes: [
          GoRoute(
            path: 'evidence',
            pageBuilder: (context, state) {
              final lotCode = state.uri.queryParameters['lot'] ?? '';
              final stageOrder = int.tryParse(
                    state.uri.queryParameters['stage'] ?? '1',
                  ) ??
                  1;
              final mode = state.uri.queryParameters['mode'] ?? 'photo';
              return _buildSmoothPage(
                state,
                TraceabilityStageEvidenceView(
                  lotCode: lotCode,
                  initialStageOrder: stageOrder,
                  initialVideoMode: mode == 'video',
                ),
                slide: true,
              );
            },
          ),
        ],
      ),
      GoRoute(
        path: '/settings',
        pageBuilder: (context, state) =>
            _buildSmoothPage(state, const CustomerSettingsView()),
      ),

      // =======================================================================
      // 2. ADMIN PORTAL ROUTES (Strictly Scoped under /admin)
      // =======================================================================
      GoRoute(path: '/admin', redirect: (context, state) => '/admin/login'),
      GoRoute(
        path: '/admin/login',
        pageBuilder: (context, state) =>
            _buildSmoothPage(state, const LoginView()),
      ),
      GoRoute(
        path: '/admin/forgot-password',
        pageBuilder: (context, state) =>
            _buildSmoothPage(state, const ForgotPasswordView(), slide: true),
      ),
      GoRoute(
        path: '/admin/reset-password',
        pageBuilder: (context, state) {
          final token = state.uri.queryParameters['token'];
          return _buildSmoothPage(
            state,
            ResetPasswordView(initialToken: token),
            slide: true,
          );
        },
      ),
      ShellRoute(
        builder: (context, state, child) => AdminShellScaffold(child: child),
        routes: [
          GoRoute(
            path: '/admin/dashboard',
            pageBuilder: (context, state) =>
                _buildSmoothPage(state, const DashboardView()),
          ),
      GoRoute(
        path: '/admin/banners',
        pageBuilder: (context, state) =>
            _buildSmoothPage(state, const BannersView()),
        routes: [
          GoRoute(
            path: 'new',
            pageBuilder: (context, state) =>
                _buildSmoothPage(state, const BannerFormView(), slide: true),
          ),
          GoRoute(
            path: ':id/edit',
            pageBuilder: (context, state) {
              final id = int.tryParse(state.pathParameters['id'] ?? '');
              return _buildSmoothPage(
                state,
                BannerFormView(bannerId: id),
                slide: true,
              );
            },
          ),
        ],
      ),
      GoRoute(
        path: '/admin/categories',
        pageBuilder: (context, state) =>
            _buildSmoothPage(state, const admin_cat.CategoriesView()),
        routes: [
          GoRoute(
            path: 'new',
            pageBuilder: (context, state) =>
                _buildSmoothPage(state, const CategoryFormView(), slide: true),
          ),
          GoRoute(
            path: ':id/edit',
            pageBuilder: (context, state) {
              final id = int.tryParse(state.pathParameters['id'] ?? '');
              return _buildSmoothPage(
                state,
                CategoryFormView(categoryId: id),
                slide: true,
              );
            },
          ),
        ],
      ),
      GoRoute(
        path: '/admin/products',
        pageBuilder: (context, state) =>
            _buildSmoothPage(state, const admin_prod.ProductsView()),
        routes: [
          GoRoute(
            path: 'new',
            pageBuilder: (context, state) =>
                _buildSmoothPage(state, const ProductFormView(), slide: true),
          ),
          GoRoute(
            path: ':id/edit',
            pageBuilder: (context, state) {
              final id = int.tryParse(state.pathParameters['id'] ?? '');
              return _buildSmoothPage(
                state,
                ProductFormView(productId: id),
                slide: true,
              );
            },
          ),
          GoRoute(
            path: ':id/restock',
            pageBuilder: (context, state) {
              final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
              return _buildSmoothPage(
                state,
                ProductRestockView(productId: id),
                slide: true,
              );
            },
          ),
        ],
      ),
      GoRoute(
        path: '/admin/traceability',
        pageBuilder: (context, state) =>
            _buildSmoothPage(state, const admin_trace.TraceabilityView()),
        routes: [
          GoRoute(
            path: 'new',
            pageBuilder: (context, state) => _buildSmoothPage(
              state,
              const RegisterCottonLotView(),
              slide: true,
            ),
          ),
          GoRoute(
            path: ':id',
            pageBuilder: (context, state) {
              final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
              return _buildSmoothPage(
                state,
                LotLifecycleView(lotId: id),
                slide: true,
              );
            },
            routes: [
              GoRoute(
                path: 'record-stage',
                pageBuilder: (context, state) {
                  final id =
                      int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
                  return _buildSmoothPage(
                    state,
                    RecordLifecycleStageView(lotId: id),
                    slide: true,
                  );
                },
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/admin/customers',
        pageBuilder: (context, state) =>
            _buildSmoothPage(state, const CustomersView()),
        routes: [
          GoRoute(
            path: ':id',
            pageBuilder: (context, state) {
              final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
              return _buildSmoothPage(
                state,
                CustomerDetailView(customerId: id),
                slide: true,
              );
            },
          ),
        ],
      ),
      GoRoute(
        path: '/admin/orders',
        pageBuilder: (context, state) =>
            _buildSmoothPage(state, const OrdersView()),
        routes: [
          GoRoute(
            path: ':id',
            pageBuilder: (context, state) {
              final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
              return _buildSmoothPage(
                state,
                admin_ord.OrderDetailView(orderId: id),
                slide: true,
              );
            },
          ),
        ],
      ),
      GoRoute(
        path: '/admin/payments',
        pageBuilder: (context, state) =>
            _buildSmoothPage(state, const PaymentsView()),
        routes: [
          GoRoute(
            path: ':id',
            pageBuilder: (context, state) {
              final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
              return _buildSmoothPage(
                state,
                PaymentDetailView(paymentId: id),
                slide: true,
              );
            },
            routes: [
              GoRoute(
                path: 'refund',
                pageBuilder: (context, state) {
                  final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
                  return _buildSmoothPage(
                    state,
                    IssueRefundView(paymentId: id),
                    slide: true,
                  );
                },
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/admin/deliveries',
        pageBuilder: (context, state) =>
            _buildSmoothPage(state, const DeliveriesView()),
        routes: [
          GoRoute(
            path: ':id',
            pageBuilder: (context, state) {
              final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
              return _buildSmoothPage(
                state,
                DeliveryDetailView(deliveryId: id),
                slide: true,
              );
            },
          ),
        ],
      ),
      GoRoute(
        path: '/admin/notifications',
        pageBuilder: (context, state) =>
            _buildSmoothPage(state, const admin_notif.NotificationsManagementView()),
        routes: [
          GoRoute(
            path: 'new',
            pageBuilder: (context, state) => _buildSmoothPage(
              state,
              const NotificationFormView(),
              slide: true,
            ),
          ),
          GoRoute(
            path: 'triggers',
            pageBuilder: (context, state) => _buildSmoothPage(
              state,
              const NotificationTriggersView(),
              slide: true,
            ),
            routes: [
              GoRoute(
                path: 'new',
                pageBuilder: (context, state) => _buildSmoothPage(
                  state,
                  const TriggerFormView(),
                  slide: true,
                ),
              ),
              GoRoute(
                path: ':id/template',
                pageBuilder: (context, state) {
                  final id =
                      int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
                  return _buildSmoothPage(
                    state,
                    TriggerTemplateEditView(triggerId: id),
                    slide: true,
                  );
                },
              ),
            ],
          ),
          GoRoute(
            path: ':id/edit',
            pageBuilder: (context, state) {
              final id = int.tryParse(state.pathParameters['id'] ?? '');
              return _buildSmoothPage(
                state,
                NotificationFormView(broadcastId: id),
                slide: true,
              );
            },
          ),
          GoRoute(
            path: ':id/logs',
            pageBuilder: (context, state) {
              final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
              return _buildSmoothPage(
                state,
                BroadcastDeliveryLogsView(broadcastId: id),
                slide: true,
              );
            },
          ),
        ],
      ),
      GoRoute(
        path: '/admin/admin-users',
        pageBuilder: (context, state) =>
            _buildSmoothPage(state, const AdminUsersView()),
      ),
      GoRoute(
        path: '/admin/settings',
        pageBuilder: (context, state) =>
            _buildSmoothPage(state, const admin_set.SettingsView()),
      ),
        ],
      ),
    ],
  );
});

class _AuthListenable extends ChangeNotifier {
  _AuthListenable(this._ref) {
    _ref.listen<AuthState>(authNotifierProvider, (_, _) {
      notifyListeners();
    });
    _ref.listen<CustomerAuthState>(customerAuthProvider, (_, _) {
      notifyListeners();
    });
  }

  final Ref _ref;
}
