import 'package:flutter/material.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';
import 'admin_header.dart';
import 'admin_sidebar.dart';

class AdminLayout extends StatefulWidget {
  final Widget child;
  final String title;
  final String? subtitle;
  final List<String> breadcrumbs;
  final Widget? primaryAction;
  final String adminName;
  final String adminRole;
  final VoidCallback onLogout;
  final bool isSuperAdmin;

  const AdminLayout({
    super.key,
    required this.child,
    required this.title,
    this.subtitle,
    this.breadcrumbs = const [],
    this.primaryAction,
    this.adminName = 'Super Admin',
    this.adminRole = 'Administrator',
    required this.onLogout,
    this.isSuperAdmin = true,
  });

  @override
  State<AdminLayout> createState() => _AdminLayoutState();
}

class _AdminLayoutState extends State<AdminLayout> {
  bool _isSidebarCollapsed = false;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  void _toggleSidebar() {
    if (AppSpacing.isDesktop(context)) {
      setState(() {
        _isSidebarCollapsed = !_isSidebarCollapsed;
      });
    } else {
      if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
        _scaffoldKey.currentState?.closeDrawer();
      } else {
        _scaffoldKey.currentState?.openDrawer();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = AppSpacing.isDesktop(context);

    return Scaffold(
      key: _scaffoldKey,
      drawer: isDesktop
          ? null
          : Drawer(
              child: AdminSidebar(
                isCollapsed: false,
                onToggleCollapse: () => _scaffoldKey.currentState?.closeDrawer(),
                onLogout: () {
                  _scaffoldKey.currentState?.closeDrawer();
                  widget.onLogout();
                },
                isSuperAdmin: widget.isSuperAdmin,
              ),
            ),
      body: Row(
        children: [
          // Persistent Sidebar on Desktop
          if (isDesktop)
            AdminSidebar(
              isCollapsed: _isSidebarCollapsed,
              onToggleCollapse: _toggleSidebar,
              onLogout: widget.onLogout,
              isSuperAdmin: widget.isSuperAdmin,
            ),

          // Main Screen Content Area
          Expanded(
            child: Column(
              children: [
                AdminHeader(
                  onToggleSidebar: _toggleSidebar,
                  isSidebarCollapsed: _isSidebarCollapsed,
                  title: widget.title,
                  subtitle: widget.subtitle,
                  breadcrumbs: widget.breadcrumbs,
                  adminName: widget.adminName,
                  adminRole: widget.adminRole,
                  onLogout: widget.onLogout,
                ),
                Expanded(
                  child: Container(
                    color: AppColors.background,
                    child: SingleChildScrollView(
                      padding: EdgeInsets.all(
                        AppSpacing.isMobile(context) ? AppSpacing.md : AppSpacing.lg,
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1400),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Page Header Section (Top of the Card) with Title, Subtitle, and Primary Action
                              Padding(
                                padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                                child: Wrap(
                                  spacing: AppSpacing.md,
                                  runSpacing: AppSpacing.md,
                                  alignment: WrapAlignment.spaceBetween,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    ConstrainedBox(
                                      constraints: const BoxConstraints(maxWidth: 800),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            widget.title,
                                            style: AppTypography.displaySmall.copyWith(
                                              fontSize: AppSpacing.isMobile(context) ? 20 : 24,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          if (widget.subtitle != null) ...[
                                            const SizedBox(height: 4),
                                            Text(
                                              widget.subtitle!,
                                              style: AppTypography.bodySmall,
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    if (widget.primaryAction != null)
                                      widget.primaryAction!,
                                  ],
                                ),
                              ),
                              widget.child,
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
