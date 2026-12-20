import 'package:flutter/material.dart';

import '../../../app/app_container.dart';
import '../../../core/constants.dart';
import '../../../core/formatters.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/job.dart';
import '../../../domain/entities/notification.dart';
import '../../../services/job_service.dart';
import '../../shell/navigation.dart';
import '../../widgets/chip_picker.dart';
import '../../widgets/feedback.dart';
import '../../widgets/section_widgets.dart';

/// Form to create a post, or to edit one ([jobId]). Either way the post goes to admin review.
class PostJobScreen extends StatefulWidget {
  const PostJobScreen({super.key, this.jobId});
  final String? jobId;

  @override
  State<PostJobScreen> createState() => _PostJobScreenState();
}

class _PostJobScreenState extends State<PostJobScreen> {
  late final Job? existing = widget.jobId == null ? null : app.repo.jobById(widget.jobId!);
  late final title = TextEditingController(text: existing?.title ?? '');
  late final stipend = TextEditingController(text: existing?.stipend ?? '');
  late final duration = TextEditingController(text: existing?.duration ?? '');
  late final description = TextEditingController(text: existing?.description ?? '');
  late String type = existing?.type ?? kJobTypes.first;
  late String category = existing?.category ?? kCategories.first;
  late String location = existing?.location ?? kLocations.first;
  late DateTime? deadline = existing?.deadline;
  late List<String> skills = [...?existing?.skills];
  final formKey = GlobalKey<FormState>();

  bool get editing => widget.jobId != null;

  @override
  void dispose() {
    for (final c in [title, stipend, duration, description]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: deadline ?? now.add(const Duration(days: 14)),
      firstDate: today(),
      lastDate: now.add(const Duration(days: 730)),
    );
    if (picked != null) setState(() => deadline = picked);
  }

  void _submit() {
    if (!formKey.currentState!.validate()) return;
    if (deadline == null) {
      showToast(context, 'Please choose an application deadline.', error: true);
      return;
    }
    final draft = JobDraft(
      title: title.text.trim(), type: type, category: category, location: location,
      stipend: stipend.text.trim(), duration: duration.text.trim(), deadline: deadline!,
      skills: skills, description: description.text.trim(),
    );
    final messenger = ScaffoldMessenger.of(context);
    final saved = runAction(context, () => app.jobs.submit(draft, editingJobId: widget.jobId));
    if (!saved) return;

    if (editing) {
      Navigator.pop(context);
    } else {
      tabRequest.value = AppLink.dashboard;
      _clearForm();
    }
    messenger.showSnackBar(SnackBar(
      content: Text(editing ? 'Changes saved. The post is back in review.' : 'Post submitted! It will go live after admin approval.'),
    ));
  }

  void _clearForm() {
    for (final c in [title, stipend, duration, description]) {
      c.clear();
    }
    setState(() {
      skills = [];
      deadline = null;
    });
  }

  String? _required(String? v) => (v == null || v.trim().isEmpty) ? 'Required' : null;

  Widget _dropdown(String label, String value, List<String> items, ValueChanged<String> onChanged) => DropdownButtonFormField<String>(
        initialValue: value,
        isExpanded: true,
        decoration: InputDecoration(labelText: label),
        items: [for (final o in items) DropdownMenuItem(value: o, child: Text(o, overflow: TextOverflow.ellipsis))],
        onChanged: (v) => onChanged(v ?? value),
      );

  @override
  Widget build(BuildContext context) {
    final body = PageBody(children: [
      PageTitle(
        editing ? 'Edit post' : 'Post an Internship / Job',
        subtitle: editing ? 'Saving changes sends the post back to our admin team for re-approval.' : 'Posts are reviewed by our admin team before going live.',
      ),
      Form(
        key: formKey,
        child: Column(children: [
          TextFormField(controller: title, decoration: const InputDecoration(labelText: 'Title', hintText: 'e.g. Web Development Intern'), validator: _required),
          const SizedBox(height: 12),
          _dropdown('Type', type, kJobTypes, (v) => setState(() => type = v)),
          const SizedBox(height: 12),
          _dropdown('Category', category, kCategories, (v) => setState(() => category = v)),
          const SizedBox(height: 12),
          _dropdown('Location', location, kLocations, (v) => setState(() => location = v)),
          const SizedBox(height: 12),
          TextFormField(controller: stipend, decoration: const InputDecoration(labelText: 'Stipend / Salary', hintText: '৳8,000/mo or Unpaid'), validator: _required),
          const SizedBox(height: 12),
          TextFormField(controller: duration, decoration: const InputDecoration(labelText: 'Duration', hintText: '3 months'), validator: _required),
          const SizedBox(height: 12),
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: _pickDate,
            child: InputDecorator(
              decoration: const InputDecoration(labelText: 'Application deadline', suffixIcon: Icon(Icons.calendar_today_rounded, size: 20)),
              child: Text(deadline == null ? 'Choose a date' : isoDate(deadline!), style: TextStyle(color: deadline == null ? AppColors.muted : AppColors.text)),
            ),
          ),
          const SectionHeader('Required skills'),
          Align(alignment: Alignment.centerLeft, child: ChipPicker(options: kSkills, selected: skills, onChanged: (v) => setState(() => skills = v))),
          const SizedBox(height: 16),
          TextFormField(
            controller: description,
            maxLines: 5,
            decoration: const InputDecoration(labelText: 'Description', alignLabelWithHint: true, hintText: 'Responsibilities, requirements, what the intern will learn…'),
            validator: _required,
          ),
        ]),
      ),
      const SizedBox(height: 18),
      FilledButton(onPressed: _submit, child: Text(editing ? 'Save & resubmit for review' : 'Submit for review')),
    ]);
    return editing ? Scaffold(appBar: AppBar(title: const Text('Edit post')), body: body) : body;
  }
}
