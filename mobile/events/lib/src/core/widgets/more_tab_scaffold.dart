import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import 'always_right_fab_location.dart';
import 'app_back_button.dart';

/// A standard, reusable scaffold for all secondary ("More") destinations
/// (e.g. Settings, Profile, Help, Staff Management, Analytics).
///
/// Features:
/// - Consistent app bar with brand-styled back navigation button.
/// - Smooth, hardware-accelerated 250ms entrance animation (fade + translate).
/// - Dynamic theme awareness (seamless Light/Dark switching).
/// - Optional subtitle header banner, actions, and floating action button.
/// - Flexible scrollable / non-scrollable body layout.
class MoreTabScaffold extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget body;
  final List<Widget>? actions;
  final Widget? floatingActionButton;
  final Widget? bottomNavigationBar;
  final bool scrollable;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onBack;

  const MoreTabScaffold({
    super.key,
    required this.title,
    this.subtitle,
    required this.body,
    this.actions,
    this.floatingActionButton,
    this.bottomNavigationBar,
    this.scrollable = true,
    this.padding = const EdgeInsets.fromLTRB(20, 12, 20, 32),
    this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    final backgroundColor = colors.background;
    final appBarColor = colors.surface;
    final textColor = colors.textPrimary;
    final subtitleColor = colors.textSecondary;
    final buttonBg = colors.surfaceRaised;

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: appBarColor,
        elevation: 0,
        scrolledUnderElevation: 1,
        centerTitle: true,
        leading: AppBackButton(
          onPressed: onBack,
          color: textColor,
          backgroundColor: buttonBg,
        ),
        title: Text(
          title,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: textColor,
            letterSpacing: -0.2,
          ),
        ),
        actions: actions,
      ),
      floatingActionButton: floatingActionButton,
      floatingActionButtonLocation: floatingActionButton != null
          ? AlwaysRightFloatFabLocation.of(context, respectBottomNav: false)
          : null,
      bottomNavigationBar: bottomNavigationBar,
      body: SafeArea(
        top: false,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.0, end: 1.0),
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
          builder: (context, value, child) {
            return Opacity(
              opacity: value,
              child: Transform.translate(
                offset: Offset(0, 12 * (1 - value)),
                child: child,
              ),
            );
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (subtitle != null && subtitle!.isNotEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
                  decoration: BoxDecoration(
                    color: colors.accentContainer,
                    border: Border(
                      bottom: BorderSide(
                        color: colors.border,
                        width: 1,
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        size: 18,
                        color: colors.accent,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          subtitle!,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: subtitleColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: scrollable
                    ? ListView(
                        physics: const BouncingScrollPhysics(),
                        padding: padding,
                        children: [body],
                      )
                    : Padding(
                        padding: padding,
                        child: body,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
