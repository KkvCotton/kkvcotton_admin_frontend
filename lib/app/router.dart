import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

// Admin Imports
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
import 'package:kkvcotton_admin_frontend/admin/features/orders/presentation/views/order_detail_view.dart'
    as admin_ord;
import 'package:kkvcotton_admin_frontend/admin/features/orders/presentation/views/orders_view.dart';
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
import 'package:kkvcotton_admin_frontend/customer/features/authentication/presentation/providers/customer_auth_provider.dart';
import 'package:kkvcotton_admin_frontend/customer/features/profile/presentation/views/customer_profile_view.dart';
import 'package:kkvcotton_admin_frontend/customer/features/addresses/presentation/views/customer_addresses_view.dart';
import 'package:kkvcotton_admin_frontend/customer/features/support/presentation/views/customer_support_view.dart';
import 'package:kkvcotton_admin_frontend/customer/features/traceability/presentation/views/traceability_view.dart';
import 'package:kkvcotton_admin_frontend/customer/features/settings/presentation/views/customer_settings_view.dart';
import 'package:kkvcotton_admin_frontend/common/components/not_found_view.dart';
import 'package:kkvcotton_admin_frontend/customer/features/notifications/presentation/views/notifications_view.dart';

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/',
    refreshListenable: _AuthListenable(ref),
    errorBuilder: (context, state) => NotFoundView(
      isAdminRoute: state.uri.path.startsWith('/admin'),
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
      GoRoute(path: '/', builder: (context, state) => const CustomerHomeView()),
      GoRoute(
        path: '/login',
        builder: (context, state) => const CustomerLoginView(),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const CustomerRegisterView(),
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (context, state) => const CustomerForgotPasswordView(),
      ),
      GoRoute(
        path: '/categories',
        builder: (context, state) => const CategoriesView(),
        routes: [
          GoRoute(
            path: ':slug',
            builder: (context, state) {
              final slug = state.pathParameters['slug'];
              return ProductsView(initialCategorySlug: slug);
            },
          ),
        ],
      ),
      GoRoute(
        path: '/products',
        builder: (context, state) {
          final cat = state.uri.queryParameters['category'];
          final search =
              state.uri.queryParameters['search'] ??
              state.uri.queryParameters['q'];
          return ProductsView(initialCategorySlug: cat, initialSearch: search);
        },
        routes: [
          GoRoute(
            path: ':slug',
            builder: (context, state) {
              final slug = state.pathParameters['slug'] ?? '';
              return ProductDetailView(slug: slug);
            },
          ),
        ],
      ),
      GoRoute(
        path: '/search',
        builder: (context, state) {
          final query = state.uri.queryParameters['q'];
          return SearchView(initialQuery: query);
        },
      ),
      GoRoute(path: '/cart', builder: (context, state) => const CartView()),
      GoRoute(
        path: '/wishlist',
        builder: (context, state) => const WishlistView(),
      ),
      GoRoute(
        path: '/checkout',
        builder: (context, state) => const CheckoutView(),
      ),
      GoRoute(
        path: '/payment/result',
        builder: (context, state) {
          final orderId =
              state.uri.queryParameters['orderId'] ?? 'KKV-ORD-2026';
          final status = state.uri.queryParameters['status'] ?? 'success';
          final method =
              state.uri.queryParameters['paymentMethod'] ?? 'RAZORPAY';
          return PaymentResultView(
            orderId: orderId,
            status: status,
            paymentMethod: method,
          );
        },
      ),
      GoRoute(
        path: '/my-orders',
        builder: (context, state) => const MyOrdersView(),
        routes: [
          GoRoute(
            path: ':id',
            builder: (context, state) {
              final id = state.pathParameters['id'] ?? '';
              return OrderDetailView(orderId: id);
            },
          ),
        ],
      ),
      GoRoute(
        path: '/profile',
        builder: (context, state) => const CustomerProfileView(),
      ),
      GoRoute(
        path: '/addresses',
        builder: (context, state) => const CustomerAddressesView(),
      ),
      GoRoute(
        path: '/notifications',
        builder: (context, state) => const NotificationsView(),
      ),
      GoRoute(
        path: '/support',
        builder: (context, state) => const CustomerSupportView(),
      ),
      GoRoute(
        path: '/traceability',
        builder: (context, state) => const TraceabilityView(),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const CustomerSettingsView(),
      ),

      // =======================================================================
      // 2. ADMIN PORTAL ROUTES (Strictly Scoped under /admin)
      // =======================================================================
      GoRoute(path: '/admin', redirect: (context, state) => '/admin/login'),
      GoRoute(
        path: '/admin/login',
        builder: (context, state) => const LoginView(),
      ),
      GoRoute(
        path: '/admin/forgot-password',
        builder: (context, state) => const ForgotPasswordView(),
      ),
      GoRoute(
        path: '/admin/reset-password',
        builder: (context, state) {
          final token = state.uri.queryParameters['token'];
          return ResetPasswordView(initialToken: token);
        },
      ),
      GoRoute(
        path: '/admin/dashboard',
        builder: (context, state) => const DashboardView(),
      ),
      GoRoute(
        path: '/admin/banners',
        builder: (context, state) => const BannersView(),
        routes: [
          GoRoute(
            path: 'new',
            builder: (context, state) => const BannerFormView(),
          ),
          GoRoute(
            path: ':id/edit',
            builder: (context, state) {
              final id = int.tryParse(state.pathParameters['id'] ?? '');
              return BannerFormView(bannerId: id);
            },
          ),
        ],
      ),
      GoRoute(
        path: '/admin/categories',
        builder: (context, state) => const admin_cat.CategoriesView(),
        routes: [
          GoRoute(
            path: 'new',
            builder: (context, state) => const CategoryFormView(),
          ),
          GoRoute(
            path: ':id/edit',
            builder: (context, state) {
              final id = int.tryParse(state.pathParameters['id'] ?? '');
              return CategoryFormView(categoryId: id);
            },
          ),
        ],
      ),
      GoRoute(
        path: '/admin/products',
        builder: (context, state) => const admin_prod.ProductsView(),
        routes: [
          GoRoute(
            path: 'new',
            builder: (context, state) => const ProductFormView(),
          ),
          GoRoute(
            path: ':id/edit',
            builder: (context, state) {
              final id = int.tryParse(state.pathParameters['id'] ?? '');
              return ProductFormView(productId: id);
            },
          ),
          GoRoute(
            path: ':id/restock',
            builder: (context, state) {
              final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
              return ProductRestockView(productId: id);
            },
          ),
        ],
      ),
      GoRoute(
        path: '/admin/traceability',
        builder: (context, state) => const admin_trace.TraceabilityView(),
        routes: [
          GoRoute(
            path: 'new',
            builder: (context, state) => const RegisterCottonLotView(),
          ),
          GoRoute(
            path: ':id',
            builder: (context, state) {
              final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
              return LotLifecycleView(lotId: id);
            },
            routes: [
              GoRoute(
                path: 'record-stage',
                builder: (context, state) {
                  final id =
                      int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
                  return RecordLifecycleStageView(lotId: id);
                },
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/admin/customers',
        builder: (context, state) => const CustomersView(),
        routes: [
          GoRoute(
            path: ':id',
            builder: (context, state) {
              final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
              return CustomerDetailView(customerId: id);
            },
          ),
        ],
      ),
      GoRoute(
        path: '/admin/orders',
        builder: (context, state) => const OrdersView(),
        routes: [
          GoRoute(
            path: ':id',
            builder: (context, state) {
              final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
              return admin_ord.OrderDetailView(orderId: id);
            },
          ),
        ],
      ),
      GoRoute(
        path: '/admin/payments',
        builder: (context, state) => const PaymentsView(),
        routes: [
          GoRoute(
            path: ':id',
            builder: (context, state) {
              final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
              return PaymentDetailView(paymentId: id);
            },
          ),
        ],
      ),
      GoRoute(
        path: '/admin/deliveries',
        builder: (context, state) => const DeliveriesView(),
        routes: [
          GoRoute(
            path: ':id',
            builder: (context, state) {
              final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
              return DeliveryDetailView(deliveryId: id);
            },
          ),
        ],
      ),
      GoRoute(
        path: '/admin/admin-users',
        builder: (context, state) => const AdminUsersView(),
      ),
      GoRoute(
        path: '/admin/settings',
        builder: (context, state) => const admin_set.SettingsView(),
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
