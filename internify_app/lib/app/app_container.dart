import '../data/app_repository.dart';
import '../data/local_storage.dart';
import '../services/admin_service.dart';
import '../services/application_service.dart';
import '../services/auth_service.dart';
import '../services/job_service.dart';
import '../services/notification_service.dart';
import '../services/profile_service.dart';
import '../services/recommendation_service.dart';
import '../services/review_service.dart';

/// Creates the repository and every service once, and wires them together.
///
/// Screens reach it through the global [app]. (A small hand-made alternative
/// to a dependency-injection package; tests simply assign a fresh container.)
class AppContainer {
  AppContainer(this.repo)
      : notifications = NotificationService(repo),
        recommendations = RecommendationService(repo),
        profiles = ProfileService(repo) {
    auth = AuthService(repo, notifications);
    jobs = JobService(repo, notifications);
    applications = ApplicationService(repo, notifications);
    reviews = ReviewService(repo, notifications);
    admin = AdminService(repo, notifications);
  }

  static Future<AppContainer> create() async => AppContainer(AppRepository(await LocalStorage.open()));

  final AppRepository repo;
  final NotificationService notifications;
  final RecommendationService recommendations;
  final ProfileService profiles;
  late final AuthService auth;
  late final JobService jobs;
  late final ApplicationService applications;
  late final ReviewService reviews;
  late final AdminService admin;
}

/// The running app's container. Set once in `main()` before `runApp`.
late AppContainer app;
