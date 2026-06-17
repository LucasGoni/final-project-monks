import 'package:flutter/material.dart';
import 'package:monk_doc/core/constants/app_breakpoints.dart';

/// Aporta padding a las pantallas internas.
class PageContainer extends StatelessWidget {
  const PageContainer({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final horizontalPadding = width < AppBreakpoints.tablet ? 16.0 : 24.0;
    final verticalPadding = width < AppBreakpoints.tablet ? 16.0 : 24.0;

    return SizedBox(
      width: double.infinity,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: horizontalPadding,
          vertical: verticalPadding,
        ),
        child: child,
      ),
    );
  }
}
