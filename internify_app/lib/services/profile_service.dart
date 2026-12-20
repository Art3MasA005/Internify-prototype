import '../core/errors.dart';
import '../core/formatters.dart';
import '../domain/entities/user.dart';
import 'service_base.dart';

/// What the profile form submits. Set [student] or [employer] depending on the role.
class ProfileForm {
  const ProfileForm({
    required this.name,
    required this.phone,
    required this.emailAlerts,
    required this.smsAlerts,
    this.student,
    this.employer,
  });

  final String name, phone;
  final bool emailAlerts, smsAlerts;
  final StudentProfile? student;
  final EmployerProfile? employer;
}

class ProfileService extends Service {
  ProfileService(super.repo);

  void save(ProfileForm form) {
    final user = requireUser();
    if (form.phone.isNotEmpty && !isValidPhone(form.phone)) throw const AppException('Please enter a valid mobile number.');
    if (form.smsAlerts && form.phone.isEmpty) throw const AppException('Add a mobile number to receive SMS alerts.');

    user.name = form.name.trim();
    user.phone = form.phone;
    user.prefs = NotificationPrefs(email: form.emailAlerts, sms: form.smsAlerts);
    if (user.isStudent && form.student != null) user.student = form.student;
    if (user.isEmployer && form.employer != null) user.employer = form.employer;
    repo.commit();
  }
}
