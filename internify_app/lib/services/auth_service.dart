import '../core/errors.dart';
import '../core/formatters.dart';
import '../core/ids.dart';
import '../domain/entities/notification.dart';
import '../domain/entities/outbox_message.dart';
import '../domain/entities/user.dart';
import 'notification_service.dart';
import 'service_base.dart';

/// What the sign-up form collects.
class SignUpRequest {
  const SignUpRequest({
    required this.role,
    required this.name,
    required this.email,
    required this.detail,
    required this.phone,
    required this.password,
  });

  final UserRole role;
  final String name, email, phone, password;

  /// University (students) or website (employers).
  final String detail;
}

/// Sign up, log in, email verification and password reset.
class AuthService extends Service {
  AuthService(super.repo, this._notifications);

  final NotificationService _notifications;

  void login(String email, String password) {
    final user = repo.userByEmail(email);
    if (user == null || user.password != password) throw const AppException('Invalid email or password.');
    _start(user);
  }

  /// One-tap login for the demo accounts.
  void loginAsDemo(String email) => _start(repo.userByEmail(email)!);

  void logout() => repo.endSession();

  void _start(AppUser user) {
    if (user.suspended) throw const AppException('This account is suspended. Contact support.');
    repo.startSession(user.id);
  }

  void signUp(SignUpRequest r) {
    if (repo.userByEmail(r.email) != null) throw const AppException('An account with this email already exists.');
    if (r.password.length < 6) throw const AppException('Password must be at least 6 characters.');
    if (r.phone.isNotEmpty && !isValidPhone(r.phone)) throw const AppException('Please enter a valid mobile number.');

    final isStudent = r.role == UserRole.student;
    final user = AppUser(
      id: newId('u'),
      role: r.role,
      name: r.name.trim(),
      email: r.email.trim().toLowerCase(),
      password: r.password,
      verified: isStudent, // employers wait for an admin
      emailVerified: false,
      verifyToken: newId('v') + newId('v'),
      phone: r.phone,
      prefs: NotificationPrefs(email: true, sms: r.phone.isNotEmpty),
      student: isStudent ? StudentProfile(university: r.detail.trim()) : null,
      employer: isStudent ? null : EmployerProfile(website: r.detail.trim()),
    );
    repo.data.users.add(user);
    if (!isStudent) {
      _notifications.notifyAdmins('New employer "${user.name}" is waiting for verification.', AppLink.admin);
    }
    _sendVerificationEmail(user);
    repo.commit();
    repo.startSession(user.id);
  }

  // ---- email verification ----
  void _sendVerificationEmail(AppUser user) {
    if (user.verifyToken.isEmpty) user.verifyToken = newId('v') + newId('v');
    _notifications.sendMessage(
      MessageChannel.email, user.email, 'Verify your Internify email',
      'Hi ${user.name}, please confirm your email address to start using Internify.',
      AppLink.verifyEmail(user.verifyToken),
    );
  }

  void resendVerificationEmail() {
    _sendVerificationEmail(requireUser());
    repo.commit();
  }

  void verifyEmail(String token) {
    final user = repo.data.users.where((u) => u.verifyToken.isNotEmpty && u.verifyToken == token).firstOrNull;
    if (user == null) throw const AppException('This verification link is invalid or was already used.');
    user.emailVerified = true;
    user.verifyToken = '';
    _notifications.notify(user, 'Your email address has been verified.', AppLink.dashboard);
    repo.commit();
  }

  // ---- password reset ----
  /// Always succeeds from the outside, so nobody can probe which emails are registered.
  void requestPasswordReset(String email) {
    final user = repo.userByEmail(email);
    if (user != null) {
      user.resetToken = newId('r') + newId('r');
      user.resetExpiry = DateTime.now().add(const Duration(minutes: 30));
      _notifications.sendMessage(
        MessageChannel.email, user.email, 'Reset your Internify password',
        'Use this link within 30 minutes to choose a new password.', AppLink.resetPassword(user.resetToken),
      );
    }
    repo.commit();
  }

  AppUser? _userForResetToken(String token) => repo.data.users
      .where((u) => u.resetToken.isNotEmpty && u.resetToken == token && (u.resetExpiry?.isAfter(DateTime.now()) ?? false))
      .firstOrNull;

  bool isResetTokenValid(String token) => _userForResetToken(token) != null;

  void resetPassword(String token, String newPassword) {
    final user = _userForResetToken(token);
    if (user == null) throw const AppException('This link has expired.');
    if (newPassword.length < 6) throw const AppException('Password must be at least 6 characters.');
    user.password = newPassword;
    user.resetToken = '';
    user.resetExpiry = null;
    repo.commit();
  }
}
