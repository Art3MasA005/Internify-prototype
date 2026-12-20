import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'app_card.dart';
import 'pills.dart';

/// Scrollable page body with standard padding.
class PageBody extends StatelessWidget {
  const PageBody({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.fromLTRB(16, 18, 16, 32), children: children);
}

/// Big page heading with an optional one-line description.
class PageTitle extends StatelessWidget {
  const PageTitle(this.title, {super.key, this.subtitle});
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, letterSpacing: -.5, color: AppColors.ink)),
          if (subtitle != null) Text(subtitle!, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
        ]),
      );
}

/// Heading of a section inside a page, with an optional count badge.
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.count});
  final String title;
  final int? count;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 26, bottom: 12),
        child: Row(children: [
          Flexible(child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, letterSpacing: -.3, color: AppColors.ink))),
          if (count != null) ...[const SizedBox(width: 8), Pill.warning('$count')],
        ]),
      );
}

/// Coloured notice box.
class InfoBanner extends StatelessWidget {
  const InfoBanner({super.key, required this.child, this.warning = false});
  final Widget child;
  final bool warning;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: warning ? const Color(0xFFFFF8E1) : AppColors.primaryLight,
          border: Border.all(color: warning ? const Color(0xFFFFE3A3) : AppColors.primarySoft),
          borderRadius: BorderRadius.circular(14),
        ),
        child: child,
      );
}

/// Shown instead of a list when there is nothing to list.
class EmptyState extends StatelessWidget {
  const EmptyState(this.message, {super.key, this.icon = Icons.inbox_outlined});
  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 24),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFDCDCEC)),
        ),
        child: Column(children: [
          Icon(icon, size: 34, color: AppColors.primarySoft),
          const SizedBox(height: 8),
          Text(message, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted)),
        ]),
      );
}

/// Number + label tile used for dashboard statistics.
class StatTile extends StatelessWidget {
  const StatTile({super.key, required this.value, required this.label});
  final int value;
  final String label;

  @override
  Widget build(BuildContext context) => AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('$value', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: AppColors.primary, height: 1.1)),
          Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
        ]),
      );
}

/// 2-column grid of [StatTile]s.
class StatGrid extends StatelessWidget {
  const StatGrid(this.stats, {super.key});

  /// (value, label) pairs.
  final List<(int, String)> stats;

  @override
  Widget build(BuildContext context) => GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 2.15,
        children: [for (final s in stats) StatTile(value: s.$1, label: s.$2)],
      );
}

/// Horizontal bar chart rows: (label, value).
class BarList extends StatelessWidget {
  const BarList(this.rows, {super.key});
  final List<(String, int)> rows;

  @override
  Widget build(BuildContext context) {
    final max = rows.fold<int>(1, (m, r) => r.$2 > m ? r.$2 : m);
    return Column(children: [
      for (final r in rows)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(children: [
            SizedBox(width: 100, child: Text(r.$1, style: const TextStyle(fontSize: 12.5))),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(value: r.$2 / max, minHeight: 10, backgroundColor: AppColors.background, color: AppColors.primary),
              ),
            ),
            SizedBox(width: 32, child: Text('${r.$2}', textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5))),
          ]),
        ),
    ]);
  }
}
