import 'package:flutter/material.dart';
import '../../theme/app_dimensions.dart';

enum DeviceScreenType {
  smallMobile,
  mobile,
  tablet,
  desktop,
  largeDesktop,
}

/// Helper utility for detecting responsive screen types and rendering
/// adaptive layouts across Mobile, Tablet, and Desktop platforms.
class ResponsiveLayout extends StatelessWidget {
  final Widget mobile;
  final Widget? tablet;
  final Widget? desktop;
  final Widget? smallMobile;

  const ResponsiveLayout({
    super.key,
    required this.mobile,
    this.tablet,
    this.desktop,
    this.smallMobile,
  });

  static DeviceScreenType getDeviceType(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width < AppDimensions.smallMobileBreakpoint) {
      return DeviceScreenType.smallMobile;
    } else if (width < AppDimensions.mobileBreakpoint) {
      return DeviceScreenType.mobile;
    } else if (width < AppDimensions.tabletBreakpoint) {
      return DeviceScreenType.tablet;
    } else if (width < AppDimensions.desktopBreakpoint) {
      return DeviceScreenType.desktop;
    } else {
      return DeviceScreenType.largeDesktop;
    }
  }

  static bool isSmallMobile(BuildContext context) =>
      MediaQuery.sizeOf(context).width < AppDimensions.smallMobileBreakpoint;

  static bool isMobile(BuildContext context) =>
      MediaQuery.sizeOf(context).width < AppDimensions.mobileBreakpoint;

  static bool isTablet(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return width >= AppDimensions.mobileBreakpoint &&
        width < AppDimensions.tabletBreakpoint;
  }

  static bool isDesktop(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= AppDimensions.tabletBreakpoint;

  static int getGridColumnCount(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width < AppDimensions.smallMobileBreakpoint) return 1;
    if (width < AppDimensions.mobileBreakpoint) return 2;
    if (width < AppDimensions.tabletBreakpoint) return 3;
    if (width < AppDimensions.desktopBreakpoint) return 4;
    return 5;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;

        if (width < AppDimensions.smallMobileBreakpoint && smallMobile != null) {
          return smallMobile!;
        } else if (width >= AppDimensions.tabletBreakpoint && desktop != null) {
          return desktop!;
        } else if (width >= AppDimensions.mobileBreakpoint && tablet != null) {
          return tablet!;
        } else {
          return mobile;
        }
      },
    );
  }
}

/// Constrains children to a centralized maximum width with responsive horizontal margins.
class ResponsiveContainer extends StatelessWidget {
  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry? padding;

  const ResponsiveContainer({
    super.key,
    required this.child,
    this.maxWidth = AppDimensions.maxContentWidth,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveLayout.isMobile(context);
    final defaultPadding = EdgeInsets.symmetric(
      horizontal: isMobile ? AppDimensions.space16 : AppDimensions.space24,
    );

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(
          padding: padding ?? defaultPadding,
          child: child,
        ),
      ),
    );
  }
}
