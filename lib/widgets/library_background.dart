import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class LibraryBackground extends StatelessWidget {
  final Widget child;

  const LibraryBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(color: AppColors.background, child: child);
  }
}
