import 'package:flutter/material.dart';

class GradientBackground extends StatelessWidget {
  final Widget child;

  const GradientBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark 
            ? [
                Colors.grey.shade900,
                Colors.black,
                Colors.grey.shade900,
              ]
            : [
                Colors.blue.shade50,
                Colors.white,
                Colors.blue.shade50,
              ],
        ),
      ),
      child: child,
    );
  }
}
