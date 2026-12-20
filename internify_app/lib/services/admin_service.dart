import '../core/errors.dart';
import '../domain/entities/job.dart';
import '../domain/entities/notification.dart';
import '../domain/entities/post_report.dart';
import '../domain/entities/user.dart';
import '../domain/match_calculator.dart';
import 'notification_service.dart';
import 'service_base.dart';

/// Moderation: verify employers, approve posts, handle reports, suspend users.
class AdminService extends Service {
  AdminService(super.repo, this._notifications);

  final NotificationService _notifications;

  // ---- reading ----
  List<AppUser> get unverifiedEmployers => repo.data.users.where((u) => u.isEmployer && !u.verified).toList();
  List<Job> get pendingJobs => repo.data.jobs.where((j) => j.status == JobStatus.pending).toList();
  List<PostReport> get openReports => repo.data.reports.where((r) => r.isOpen).toList();
  List<Job> get allJobsNewestFirst => repo.data.jobs.toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  List<AppUser> get manageableUsers => repo.data.users.where((u) => !u.isAdmin).toList();

  // ---- actions ----
  /// Make a post live and notify students whose profile matches it.
  void approveJob(String jobId) {
    requireUser(UserRole.admin);
    final job = _job(jobId);
    final employer = repo.userById(job.employerId)!;
    if (!employer.verified) throw const AppException('Verify this employer before approving their posts.');

    job.status = JobStatus.approved;
    _notifications.notify(employer, 'Your post "${job.title}" is now live.', AppLink.job(job.id));
    for (final student in repo.data.users.where((u) => u.isStudent && !u.suspended)) {
      final score = calculateMatch(student.studentProfile, job);
      if (isGoodMatch(score)) {
        _notifications.notify(student, 'New match: "${job.title}" at ${employer.name} ($score% match).', AppLink.job(job.id));
      }
    }
    repo.commit();
  }

  /// Reject a pending post or take a live one down.
  void rejectJob(String jobId) {
    requireUser(UserRole.admin);
    final job = _job(jobId);
    job.status = JobStatus.rejected;
    for (final r in repo.data.reports.where((r) => r.jobId == jobId && r.isOpen)) {
      r.status = ReportStatus.actioned;
    }
    _notifications.notify(
      repo.userById(job.employerId)!, 'Your post "${job.title}" was not approved. Please review our posting guidelines.', AppLink.dashboard,
    );
    repo.commit();
  }

  void verifyEmployer(String employerId) {
    requireUser(UserRole.admin);
    final employer = repo.userById(employerId) ?? (throw const AppException('User not found.'));
    employer.verified = true;
    _notifications.notify(employer, 'Your company has been verified. Your posts can now go live.', AppLink.dashboard);
    repo.commit();
  }

  void toggleSuspend(String userId) {
    final user = repo.userById(userId) ?? (throw const AppException('User not found.'));
    user.suspended = !user.suspended;
    repo.commit();
  }

  void dismissReport(String reportId) {
    final report = repo.data.reports.where((r) => r.id == reportId).firstOrNull;
    if (report == null) return;
    report.status = ReportStatus.dismissed;
    repo.commit();
  }

  /// Remove the reported post (which also closes the report).
  void removeReportedPost(String reportId) {
    final report = repo.data.reports.where((r) => r.id == reportId).firstOrNull;
    if (report != null) rejectJob(report.jobId);
  }

  Job _job(String id) => repo.jobById(id) ?? (throw const AppException('Post not found.'));
}
