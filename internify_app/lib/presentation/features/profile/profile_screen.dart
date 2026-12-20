import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../../app/app_container.dart';
import '../../../core/constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/user.dart';
import '../../../services/profile_service.dart';
import '../../shell/navigation.dart';
import '../../widgets/avatar.dart';
import '../../widgets/chip_picker.dart';
import '../../widgets/feedback.dart';
import '../../widgets/pills.dart';
import '../../widgets/reviews_list.dart';
import '../../widgets/section_widgets.dart';
import '../jobs/company_screen.dart';

/// Edit your own profile (student / employer / admin), notification settings, reviews and log out.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final AppUser user = app.repo.currentUser!;

  // Fields every role has.
  late final name = TextEditingController(text: user.name);
  late final phone = TextEditingController(text: user.phone);
  late bool emailAlerts = user.prefs.email;
  late bool smsAlerts = user.prefs.sms;

  // Student fields.
  late final university = TextEditingController(text: user.student?.university ?? '');
  late final department = TextEditingController(text: user.student?.department ?? '');
  late final year = TextEditingController(text: user.student?.year ?? '');
  late final bio = TextEditingController(text: user.student?.bio ?? '');
  late List<String> skills = [...?user.student?.skills];
  late List<String> categories = [...?user.student?.categories];
  late String resume = user.student?.resume ?? '';

  // Employer fields.
  late final website = TextEditingController(text: user.employer?.website ?? '');
  late final about = TextEditingController(text: user.employer?.about ?? '');

  // Student: preferred location. Employer: company location.
  late String location = user.student?.location ?? user.employer?.location ?? kLocations.first;

  @override
  void dispose() {
    for (final c in [name, phone, university, department, year, bio, website, about]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickCv() async {
    final file = await FilePicker.pickFile(type: FileType.custom, allowedExtensions: ['pdf']);
    if (file == null || !mounted) return;
    final size = await file.length() ?? 0;
    if (!mounted) return;
    if (size > kMaxCvBytes) {
      showToast(context, 'CV must be smaller than 5 MB.', error: true);
      return;
    }
    setState(() => resume = file.name);
  }

  void _save() {
    final form = ProfileForm(
      name: name.text,
      phone: phone.text.trim(),
      emailAlerts: emailAlerts,
      smsAlerts: smsAlerts,
      student: user.isStudent
          ? StudentProfile(
              university: university.text.trim(), department: department.text.trim(), year: year.text.trim(),
              location: location, skills: skills, categories: categories, bio: bio.text.trim(), resume: resume,
            )
          : null,
      employer: user.isEmployer ? EmployerProfile(website: website.text.trim(), location: location, about: about.text.trim()) : null,
    );
    runAction(context, () => app.profiles.save(form), success: 'Profile saved.');
  }

  Future<void> _resetDemo() async {
    await app.repo.reset();
    if (mounted) showToast(context, 'Demo data has been reset.');
  }

  @override
  Widget build(BuildContext context) {
    final rating = app.reviews.ratingFor(user.id);
    final title = switch (user.role) {
      UserRole.employer => 'Company Profile',
      UserRole.admin => 'My Account',
      UserRole.student => 'My Profile',
    };

    return PageBody(children: [
      Row(children: [
        Avatar(name: user.name, id: user.id, size: 54),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: -.4, color: AppColors.ink)),
            Text(user.email, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
            Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
              if (user.isEmployer)
                user.verified
                    ? const Text('✔ Verified employer', style: TextStyle(color: AppColors.successFg, fontWeight: FontWeight.w600, fontSize: 12))
                    : Pill.warning('Verification pending'),
              if (rating != null) Text('★ ${rating.averageText}', style: const TextStyle(color: AppColors.star, fontWeight: FontWeight.w600)),
            ]),
          ]),
        ),
      ]),
      const SizedBox(height: 18),
      TextField(controller: name, decoration: InputDecoration(labelText: user.isEmployer ? 'Company name' : 'Full name')),
      if (user.isStudent) ..._studentFields(),
      if (user.isEmployer) ..._employerFields(),
      const SectionHeader('Notification settings'),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        value: emailAlerts,
        onChanged: (v) => setState(() => emailAlerts = v),
        title: const Text('Email me about matches, applications and status updates', style: TextStyle(fontSize: 14)),
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        value: smsAlerts,
        onChanged: (v) => setState(() => smsAlerts = v),
        title: const Text('Also send SMS alerts', style: TextStyle(fontSize: 14)),
      ),
      const SizedBox(height: 6),
      TextField(controller: phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Mobile number', hintText: '+8801XXXXXXXXX')),
      const SizedBox(height: 18),
      FilledButton(onPressed: _save, child: const Text('Save')),
      if (user.isEmployer)
        TextButton(onPressed: () => pushScreen(context, CompanyScreen(user.id)), child: const Text('View public company page →')),
      if (!user.isAdmin) ...[
        SectionHeader(user.isEmployer ? 'Reviews from students' : 'Reviews from employers'),
        ReviewsList(user.id),
      ],
      const Divider(height: 40),
      OutlinedButton.icon(
        style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger, side: const BorderSide(color: Color(0xFFF2C4BE))),
        onPressed: app.auth.logout,
        icon: const Icon(Icons.logout_rounded),
        label: const Text('Log out'),
      ),
      TextButton(onPressed: _resetDemo, child: const Text('Reset demo data', style: TextStyle(color: AppColors.muted))),
    ]);
  }

  List<Widget> _studentFields() => [
        const SizedBox(height: 12),
        TextField(controller: university, decoration: const InputDecoration(labelText: 'University')),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: TextField(controller: department, decoration: const InputDecoration(labelText: 'Department'))),
          const SizedBox(width: 10),
          Expanded(child: TextField(controller: year, decoration: const InputDecoration(labelText: 'Year', hintText: 'e.g. 3rd Year'))),
        ]),
        const SizedBox(height: 12),
        _locationDropdown('Preferred location'),
        const SectionHeader('Skills'),
        ChipPicker(options: kSkills, selected: skills, onChanged: (v) => setState(() => skills = v)),
        const SectionHeader('Interested categories'),
        ChipPicker(options: kCategories, selected: categories, onChanged: (v) => setState(() => categories = v)),
        const SizedBox(height: 16),
        TextField(controller: bio, maxLines: 3, decoration: const InputDecoration(labelText: 'Short bio', alignLabelWithHint: true)),
        const SizedBox(height: 14),
        const Text('Resume / CV (PDF, max 5 MB)', style: TextStyle(fontWeight: FontWeight.w500)),
        const SizedBox(height: 6),
        Row(children: [
          OutlinedButton.icon(onPressed: _pickCv, icon: const Icon(Icons.upload_file_rounded), label: const Text('Choose PDF')),
          const SizedBox(width: 10),
          Expanded(child: Text(resume.isEmpty ? 'none' : resume, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600))),
        ]),
        const Text('The prototype stores only the file name; real file storage comes with the backend.', style: TextStyle(color: AppColors.muted, fontSize: 11)),
      ];

  List<Widget> _employerFields() => [
        const SizedBox(height: 12),
        TextField(controller: website, decoration: const InputDecoration(labelText: 'Website')),
        const SizedBox(height: 12),
        _locationDropdown('Location'),
        const SizedBox(height: 12),
        TextField(controller: about, maxLines: 4, decoration: const InputDecoration(labelText: 'About the company', alignLabelWithHint: true)),
      ];

  Widget _locationDropdown(String label) => DropdownButtonFormField<String>(
        initialValue: location,
        isExpanded: true,
        decoration: InputDecoration(labelText: label),
        items: [for (final l in kLocations) DropdownMenuItem(value: l, child: Text(l))],
        onChanged: (v) => setState(() => location = v ?? location),
      );
}
