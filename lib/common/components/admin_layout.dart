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
  final String? backLabel;
  final VoidCallback? onBack;
  final String? topRightLabel;
  final Widget? topRightAction;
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
    this.backLabel,
    this.onBack,
    this.topRightLabel,
    this.topRightAction,
    this.adminName = 'Super Admin',
    this.adminRole = 'Administrator',
    required this.onLogout,
    this.isSuperAdmin = true,
  });

  @override
  State<AdminLayout> createState() => _AdminLayoutState();
}

class _AdminLayoutState extends State<AdminLayout> {
  static bool _persistedSidebarCollapsed = false;
  late bool _isSidebarCollapsed;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    _isSidebarCollapsed = _persistedSidebarCollapsed;
  }

  void _toggleSidebar() {
    if (AppSpacing.isDesktop(context)) {
      setState(() {
        _isSidebarCollapsed = !_isSidebarCollapsed;
        _persistedSidebarCollapsed = _isSidebarCollapsed;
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
                              if (widget.backLabel != null ||
                                  widget.topRightLabel != null ||
                                  widget.topRightAction != null)
                                Padding(
                                  padding: const EdgeInsets.only(
                                    bottom: AppSpacing.md,
                                  ),
                                  child: Wrap(
                                    alignment: WrapAlignment.spaceBetween,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    spacing: AppSpacing.md,
                                    runSpacing: AppSpacing.xs,
                                    children: [
                                      if (widget.backLabel != null &&
                                          widget.onBack != null)
                                        InkWell(
                                          onTap: widget.onBack,
                                          borderRadius: AppSpacing.roundedSm,
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 4,
                                              vertical: 4,
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                const Icon(
                                                  Icons.arrow_back,
                                                  size: 16,
                                                  color:
                                                      AppColors.textSecondary,
                                                ),
                                                const SizedBox(width: 6),
                                                Text(
                                                  widget.backLabel!,
                                                  style: AppTypography
                                                      .labelMedium
                                                      .copyWith(
                                                        color: AppColors
                                                            .textSecondary,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        )
                                      else
                                        const SizedBox.shrink(),
                                      if (widget.topRightAction != null)
                                        widget.topRightAction!
                                      else if (widget.topRightLabel != null)
                                        Text(
                                          widget.topRightLabel!,
                                          style: AppTypography.labelSmall
                                              .copyWith(
                                                color: AppColors.textSecondary,
                                                fontWeight: FontWeight.w500,
                                              ),
                                        ),
                                    ],
                                  ),
                                ),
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
                                            style: (AppSpacing.isMobile(context)
                                                    ? AppTypography.headlineMedium
                                                    : AppTypography.displaySmall)
                                                .copyWith(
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
