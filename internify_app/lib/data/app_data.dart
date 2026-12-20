import '../core/json.dart';
import '../domain/entities/job.dart';
import '../domain/entities/job_application.dart';
import '../domain/entities/notification.dart';
import '../domain/entities/outbox_message.dart';
import '../domain/entities/post_report.dart';
import '../domain/entities/review.dart';
import '../domain/entities/user.dart';

/// Everything the app stores, in one object. Today it is saved on the device;
/// later the same lists will come from the Laravel API.
class AppData {
  AppData({
    required this.users,
    required this.jobs,
    required this.applications,
    required this.reviews,
    required this.notifications,
    required this.outbox,
    required this.reports,
  });

  final List<AppUser> users;
  final List<Job> jobs;
  final List<JobApplication> applications;
  final List<Review> reviews;
  final List<AppNotification> notifications;
  final List<OutboxMessage> outbox;
  final List<PostReport> reports;

  factory AppData.fromJson(Json j) {
    List<T> list<T>(String key, T Function(Json) build) =>
        (j[key] as List).map((e) => build(e as Json)).toList();
    return AppData(
      users: list('users', AppUser.fromJson),
      jobs: list('jobs', Job.fromJson),
      applications: list('applications', JobApplication.fromJson),
      reviews: list('reviews', Review.fromJson),
      notifications: list('notifications', AppNotification.fromJson),
      outbox: list('outbox', OutboxMessage.fromJson),
      reports: list('reports', PostReport.fromJson),
    );
  }

  Json toJson() => {
        'users': users.map((e) => e.toJson()).toList(),
        'jobs': jobs.map((e) => e.toJson()).toList(),
        'applications': applications.map((e) => e.toJson()).toList(),
        'reviews': reviews.map((e) => e.toJson()).toList(),
        'notifications': notifications.map((e) => e.toJson()).toList(),
        'outbox': outbox.map((e) => e.toJson()).toList(),
        'reports': reports.map((e) => e.toJson()).toList(),
      };
}
