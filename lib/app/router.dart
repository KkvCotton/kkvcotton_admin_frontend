import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/admin/features/admin_users/presentation/views/admin_users_view.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/presentation/providers/auth_provider.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/presentation/views/forgot_password_view.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/presentation/views/login_view.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/presentation/views/reset_password_view.dart';
import 'package:kkvcotton_admin_frontend/admin/features/banners/presentation/views/banner_form_view.dart';
import 'package:kkvcotton_admin_frontend/admin/features/banners/presentation/views/banners_view.dart';
import 'package:kkvcotton_admin_frontend/admin/features/categories/presentation/views/categories_view.dart';
import 'package:kkvcotton_admin_frontend/admin/features/categories/presentation/views/category_form_view.dart';
import 'package:kkvcotton_admin_frontend/admin/features/customers/presentation/views/customer_detail_view.dart';
import 'package:kkvcotton_admin_frontend/admin/features/customers/presentation/views/customers_view.dart';
import 'package:kkvcotton_admin_frontend/admin/features/dashboard/presentation/views/dashboard_view.dart';
import 'package:kkvcotton_admin_frontend/admin/features/deliveries/presentation/views/deliveries_view.dart';
import 'package:kkvcotton_admin_frontend/admin/features/deliveries/presentation/views/delivery_detail_view.dart';
import 'package:kkvcotton_admin_frontend/admin/features/orders/presentation/views/order_detail_view.dart';
import 'package:kkvcotton_admin_frontend/admin/features/orders/presentation/views/orders_view.dart';
import 'package:kkvcotton_admin_frontend/admin/features/payments/presentation/views/payment_detail_view.dart';
import 'package:kkvcotton_admin_frontend/admin/features/payments/presentation/views/payments_view.dart';
import 'package:kkvcotton_admin_frontend/admin/features/products/presentation/views/product_form_view.dart';
import 'package:kkvcotton_admin_frontend/admin/features/products/presentation/views/products_view.dart';
import 'package:kkvcotton_admin_frontend/admin/features/settings/presentation/views/settings_view.dart';

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/dashboard',
    refreshListenable: _AuthListenable(ref),
    redirect: (BuildContext context, GoRouterState state) {
      final authState = ref.read(authNotifierProvider);
      final location = state.uri.path;

      final isPublicRoute = location == '/login' ||
          location == '/forgot-password' ||
          location == '/reset-password';

      // 1. If not authenticated, redirect to /login
      if (!authState.isAuthenticated && authState.status != AuthStatus.initial) {
        if (!isPublicRoute) {
          return '/login';
        }
        return null;
      }

      // 2. If authenticated, redirect away from public auth pages to /dashboard
      if (authState.isAuthenticated) {
        if (isPublicRoute) {
          return '/dashboard';
        }

        // 3. Super Admin role guard
        if (location.startsWith('/admin-users') && !authState.isSuperAdmin) {
          return '/dashboard';
        }
      }

      return null;
    },
    routes: [
      // Authentication Routes
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginView(),
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (context, state) => const ForgotPasswordView(),
      ),
      GoRoute(
        path: '/reset-password',
        builder: (context, state) {
          final token = state.uri.queryParameters['token'];
          return ResetPasswordView(initialToken: token);
        },
      ),

      // Protected Admin Portal Routes
      GoRoute(
        path: '/dashboard',
        builder: (context, state) => const DashboardView(),
      ),

      // Banners
      GoRoute(
        path: '/banners',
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

      // Categories
      GoRoute(
        path: '/categories',
        builder: (context, state) => const CategoriesView(),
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

      // Products
      GoRoute(
        path: '/products',
        builder: (context, state) => const ProductsView(),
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
        ],
      ),

      // Customers
      GoRoute(
        path: '/customers',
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

      // Orders
      GoRoute(
        path: '/orders',
        builder: (context, state) => const OrdersView(),
        routes: [
          GoRoute(
            path: ':id',
            builder: (context, state) {
              final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
              return OrderDetailView(orderId: id);
            },
          ),
        ],
      ),

      // Payments
      GoRoute(
        path: '/payments',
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

      // Deliveries
      GoRoute(
        path: '/deliveries',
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

      // Staff Management (Super Admin)
      GoRoute(
        path: '/admin-users',
        builder: (context, state) => const AdminUsersView(),
      ),

      // Store Settings
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsView(),
      ),
    ],
  );
});

class _AuthListenable extends ChangeNotifier {
  _AuthListenable(this._ref) {
    _ref.listen<AuthState>(authNotifierProvider, (_, _) {
      notifyListeners();
    });
  }

  final Ref _ref;
}
