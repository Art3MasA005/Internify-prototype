import '../core/errors.dart';
import '../data/app_repository.dart';
import '../domain/entities/user.dart';

/// Shared helpers for all services.
abstract class Service {
  Service(this.repo);

  final AppRepository repo;

  AppUser? get currentUser => repo.currentUser;

  /// The signed-in user, or an error if nobody (or the wrong kind of user) is signed in.
  AppUser requireUser([UserRole? role]) {
    final u = repo.currentUser;
    if (u == null) throw const AppException('Please log in first.');
    if (role != null && u.role != role) throw const AppException('Not allowed.');
    return u;
  }

  /// Applying and posting need a confirmed email address.
  AppUser requireVerifiedEmail([UserRole? role]) {
    final u = requireUser(role);
    if (!u.emailVerified) throw const AppException('Please verify your email first (see Demo inbox).');
    return u;
  }
}
