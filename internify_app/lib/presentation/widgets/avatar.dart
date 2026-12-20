import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Coloured rounded square with the first letter of a name (company or person).
class Avatar extends StatelessWidget {
  const Avatar({super.key, required this.name, required this.id, this.size = 46});

  final String name, id;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = AppColors.avatarFor(id);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * .3),
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [color, Color.lerp(color, Colors.black, .18)!]),
      ),
      child: Text(
        name.isEmpty ? '?' : name[0].toUpperCase(),
        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: size * .42),
      ),
    );
  }
}
