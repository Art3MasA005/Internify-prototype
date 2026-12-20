import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Logo square + "Internify" wordmark.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 32});
  final double size;

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(size * .3),
            gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AppColors.primary, Color(0xFF9B8CFF)]),
            boxShadow: const [BoxShadow(color: Color(0x596C5CE7), blurRadius: 10, offset: Offset(0, 4))],
          ),
          child: Text('I', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: size * .52)),
        ),
        const SizedBox(width: 10),
        const Text('Internify', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 19, letterSpacing: -.4, color: AppColors.ink)),
      ]);
}
