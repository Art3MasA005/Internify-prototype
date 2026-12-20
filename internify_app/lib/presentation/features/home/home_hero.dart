import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

/// Gradient header of the home page: headline, search box, call-to-action buttons and live stats.
class HomeHero extends StatefulWidget {
  const HomeHero({
    super.key,
    required this.liveJobs,
    required this.verifiedEmployers,
    required this.students,
    required this.onSearch,
    required this.onBrowse,
    required this.onPostJob,
  });

  final int liveJobs, verifiedEmployers, students;
  final ValueChanged<String> onSearch;
  final VoidCallback onBrowse, onPostJob;

  @override
  State<HomeHero> createState() => _HomeHeroState();
}

class _HomeHeroState extends State<HomeHero> {
  final query = TextEditingController();

  @override
  void dispose() {
    query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Container(
        clipBehavior: Clip.antiAlias,
        decoration: const BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF4B3BC9), Color(0xFF6C5CE7), Color(0xFF9B8CFF)]),
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
        ),
        child: Stack(children: [
          const Positioned(right: -50, top: -40, child: _Circle(170, .10)),
          const Positioned(left: -60, bottom: 40, child: _Circle(150, .07)),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 28, 22, 26),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: .16), borderRadius: BorderRadius.circular(20)),
                child: const Text('✨ Smart internship matching', style: TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w500)),
              ),
              const SizedBox(height: 16),
              const Text(
                'A Passion For Opportunities',
                style: TextStyle(color: Colors.white, fontSize: 32, height: 1.12, fontWeight: FontWeight.w700, letterSpacing: -1),
              ),
              const SizedBox(height: 10),
              Text(
                'Find internships that match your skills, or discover talented students for your team.',
                style: TextStyle(color: Colors.white.withValues(alpha: .88), fontSize: 14.5, height: 1.5),
              ),
              const SizedBox(height: 20),
              _SearchBox(controller: query, onSubmit: widget.onSearch),
              const SizedBox(height: 16),
              Wrap(spacing: 10, runSpacing: 10, children: [
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: AppColors.primary),
                  onPressed: widget.onBrowse,
                  child: const Text('Browse Internships'),
                ),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Colors.white70)),
                  onPressed: widget.onPostJob,
                  child: const Text('Post a Job'),
                ),
              ]),
              const SizedBox(height: 24),
              Row(children: [
                _Stat('${widget.liveJobs}', 'Live internships'),
                const SizedBox(width: 10),
                _Stat('${widget.verifiedEmployers}', 'Verified employers'),
                const SizedBox(width: 10),
                _Stat('${widget.students}', 'Students'),
              ]),
            ]),
          ),
        ]),
      );
}

class _Circle extends StatelessWidget {
  const _Circle(this.size, this.opacity);
  final double size, opacity;

  @override
  Widget build(BuildContext context) =>
      Container(width: size, height: size, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: opacity)));
}

class _SearchBox extends StatelessWidget {
  const _SearchBox({required this.controller, required this.onSubmit});
  final TextEditingController controller;
  final ValueChanged<String> onSubmit;

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 24, offset: Offset(0, 10))],
        ),
        child: TextField(
          controller: controller,
          textInputAction: TextInputAction.search,
          onSubmitted: onSubmit,
          decoration: InputDecoration(
            hintText: 'Search role, skill or company…',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: IconButton(icon: const Icon(Icons.arrow_forward_rounded, color: AppColors.primary), onPressed: () => onSubmit(controller.text)),
            filled: false,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
          ),
        ),
      );
}

class _Stat extends StatelessWidget {
  const _Stat(this.value, this.label);
  final String value, label;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .14),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withValues(alpha: .22)),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(value, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700)),
            Text(label, style: TextStyle(color: Colors.white.withValues(alpha: .85), fontSize: 11)),
          ]),
        ),
      );
}
