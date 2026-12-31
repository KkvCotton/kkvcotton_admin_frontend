import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/core/utils/responsive_layout.dart';

import 'customer_header.dart';
import 'customer_bottom_nav.dart';
import 'customer_drawer.dart';
import 'customer_footer.dart';

class CustomerScaffold extends StatelessWidget {
  final Widget body;
  final bool showBottomNav;
  final bool showFooter;
  final bool scrollable;
  final Widget? floatingActionButton;

  const CustomerScaffold({
    super.key,
    required this.body,
    this.showBottomNav = true,
    this.showFooter = true,
    this.scrollable = true,
    this.floatingActionButton,
  });

  @override
  Widget build(BuildContext context) {
    final isDesktop = ResponsiveLayout.isDesktop(context);
    final canPop = context.canPop();

    Widget content = body;

    if (scrollable) {
      content = SingleChildScrollView(
        child: Column(children: [body, if (showFooter) const CustomerFooter()]),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.cottonWhite,
      appBar: const CustomerHeader(),
      drawer: (isDesktop || canPop) ? null : const CustomerDrawer(),
      drawerEnableOpenDragGesture: !isDesktop && !canPop,
      body: content,
      bottomNavigationBar: (!isDesktop && showBottomNav)
          ? const CustomerBottomNav()
          : null,
      floatingActionButton: floatingActionButton,
    );
  }
}
