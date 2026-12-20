import 'package:flutter/material.dart';

import '../../../app/app_container.dart';
import '../../../core/constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../services/job_service.dart';
import '../../widgets/fade_in.dart';
import '../../widgets/live.dart';
import '../../widgets/section_widgets.dart';
import 'job_card.dart';

/// Search and filter all open jobs.
class BrowseScreen extends StatefulWidget {
  const BrowseScreen({super.key, this.initialQuery = ''});
  final String initialQuery;

  @override
  State<BrowseScreen> createState() => _BrowseScreenState();
}

class _BrowseScreenState extends State<BrowseScreen> {
  late final TextEditingController query = TextEditingController(text: widget.initialQuery);
  late JobFilter filter = JobFilter(query: widget.initialQuery);

  @override
  void dispose() {
    query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Live(
        builder: (context) {
          final user = app.repo.currentUser;
          final isStudent = user?.isStudent ?? false;
          final jobs = app.jobs.search(filter, viewer: user);

          return ListView(padding: const EdgeInsets.fromLTRB(16, 18, 16, 32), children: [
            const PageTitle('Browse Internships', subtitle: 'Find the right opportunity'),
            TextField(
              controller: query,
              decoration: const InputDecoration(hintText: 'Search role, skill or company…', prefixIcon: Icon(Icons.search_rounded)),
              onChanged: (v) => setState(() => filter = filter.copyWith(query: v)),
            ),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: _FilterDropdown('Category', kCategories, filter.category, (v) => setState(() => filter = filter.copyWith(category: v)))),
              const SizedBox(width: 8),
              Expanded(child: _FilterDropdown('Type', kJobTypes, filter.type, (v) => setState(() => filter = filter.copyWith(type: v)))),
            ]),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: _FilterDropdown('Location', kLocations, filter.location, (v) => setState(() => filter = filter.copyWith(location: v)))),
              if (isStudent) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: _FilterDropdown(
                    'Sort', const ['Best match'], filter.bestMatchFirst ? 'Best match' : '',
                    (v) => setState(() => filter = filter.copyWith(bestMatchFirst: v == 'Best match')),
                    anyLabel: 'Newest',
                  ),
                ),
              ],
            ]),
            Padding(
              padding: const EdgeInsets.only(top: 14, bottom: 12),
              child: Text(
                '${jobs.length} ${jobs.length == 1 ? 'opportunity' : 'opportunities'} found',
                style: const TextStyle(color: AppColors.muted, fontSize: 13),
              ),
            ),
            if (jobs.isEmpty) const EmptyState('No internships match your filters.', icon: Icons.search_off_rounded),
            for (final (i, job) in jobs.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: FadeIn(
                  index: i,
                  child: JobCard(job, matchScore: isStudent ? app.recommendations.matchFor(user!, job) : null),
                ),
              ),
          ]);
        },
      );
}

/// Drop-down where the first entry ("All ...") clears the filter (value '').
class _FilterDropdown extends StatelessWidget {
  const _FilterDropdown(this.label, this.options, this.value, this.onChanged, {this.anyLabel});

  final String label, value;
  final String? anyLabel;
  final List<String> options;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<String>(
        initialValue: value,
        isExpanded: true,
        decoration: InputDecoration(labelText: label, contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10)),
        items: [
          DropdownMenuItem(value: '', child: Text(anyLabel ?? 'All')),
          for (final o in options) DropdownMenuItem(value: o, child: Text(o)),
        ],
        onChanged: (v) => onChanged(v ?? ''),
      );
}
