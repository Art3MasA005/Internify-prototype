import '../core/errors.dart';
import '../core/ids.dart';
import '../domain/entities/job_application.dart';
import '../domain/entities/notification.dart';
import '../domain/entities/user.dart';
import 'notification_service.dart';
import 'service_base.dart';

/// Applying to jobs and managing applications.
class ApplicationService extends Service {
  ApplicationService(super.repo, this._notifications);

  final NotificationService _notifications;

  // ---- reading ----
  List<JobApplication> forStudent(String studentId) =>
      repo.data.applications.where((a) => a.studentId == studentId).toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  List<JobApplication> forJob(String jobId) =>
      repo.data.applications.where((a) => a.jobId == jobId).toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  /// Applications to any of this employer's posts.
  List<JobApplication> forEmployer(String employerId) {
    final jobIds = repo.data.jobs.where((j) => j.employerId == employerId).map((j) => j.id).toSet();
    return repo.data.applications.where((a) => jobIds.contains(a.jobId)).toList();
  }

  JobApplication? find(String jobId, String studentId) =>
      repo.data.applications.where((a) => a.jobId == jobId && a.studentId == studentId).firstOrNull;

  // ---- student actions ----
  void apply(String jobId, String cover) {
    final student = requireVerifiedEmail(UserRole.student);
    if (!student.studentProfile.hasResume) throw const AppException('Please add your CV in your profile first.');
    final job = repo.jobById(jobId);
    if (job == null || !job.isOpen) throw const AppException('This post is no longer open.');
    if (find(jobId, student.id) != null) throw const AppException('You have already applied.');

    repo.data.applications.add(
      JobApplication(id: newId('a'), jobId: jobId, studentId: student.id, cover: cover.trim(), createdAt: DateTime.now()),
    );
    final employer = repo.userById(job.employerId)!;
    _notifications.notify(employer, 'New application from ${student.name} for "${job.title}".', AppLink.applicants(job.id));
    repo.commit();
  }

  void withdraw(String applicationId) {
    final student = requireUser(UserRole.student);
    final application = _byId(applicationId);
    if (application.studentId != student.id) throw const AppException('Not allowed.');
    final job = repo.jobById(application.jobId)!;
    repo.data.applications.remove(application);
    _notifications.notify(repo.userById(job.employerId)!, '${student.name} withdrew their application for "${job.title}".', AppLink.applicants(job.id));
    repo.commit();
  }

  // ---- employer actions ----
  /// Shortlist, accept or reject. Only the employer who owns the job can do this.
  void decide(String applicationId, ApplicationStatus status) {
    final employer = requireUser(UserRole.employer);
    final application = _byId(applicationId);
    final job = repo.jobById(application.jobId)!;
    if (job.employerId != employer.id) throw const AppException('Not allowed.');

    application.status = status;
    _notifications.notify(
      repo.userById(application.studentId)!,
      'Your application for "${job.title}" was ${status.label.toLowerCase()}.',
      AppLink.applications,
    );
    repo.commit();
  }

  JobApplication _byId(String id) =>
      repo.data.applications.where((a) => a.id == id).firstOrNull ?? (throw const AppException('Application not found.'));
}
