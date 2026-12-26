import 'package:flutter/material.dart';

/// Keeps long forms usable in portrait and landscape layouts.
class ResponsiveFormContainer extends StatelessWidget {
  const ResponsiveFormContainer({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SizedBox(width: double.infinity, child: child),
          ),
        ),
      ),
    );
  }
}
