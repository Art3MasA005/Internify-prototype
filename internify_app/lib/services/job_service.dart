import '../core/errors.dart';
import '../core/formatters.dart';
import '../core/ids.dart';
import '../domain/entities/job.dart';
import '../domain/entities/notification.dart';
import '../domain/entities/post_report.dart';
import '../domain/entities/user.dart';
import '../domain/match_calculator.dart';
import 'notification_service.dart';
import 'service_base.dart';

/// What the "post a job" form submits.
class JobDraft {
  const JobDraft({
    required this.title,
    required this.type,
    required this.category,
    required this.location,
    required this.stipend,
    required this.duration,
    required this.deadline,
    required this.skills,
    required this.description,
  });

  final String title, type, category, location, stipend, duration, description;
  final DateTime deadline;
  final List<String> skills;
}

/// Filters on the Browse screen. Empty text = "any".
class JobFilter {
  const JobFilter({this.query = '', this.category = '', this.type = '', this.location = '', this.bestMatchFirst = false});

  final String query, category, type, location;
  final bool bestMatchFirst;

  JobFilter copyWith({String? query, String? category, String? type, String? location, bool? bestMatchFirst}) => JobFilter(
        query: query ?? this.query,
        category: category ?? this.category,
        type: type ?? this.type,
        location: location ?? this.location,
        bestMatchFirst: bestMatchFirst ?? this.bestMatchFirst,
      );
}

class JobService extends Service {
  JobService(super.repo, this._notifications);

  final NotificationService _notifications;

  // ---- reading ----
  List<Job> get openJobs => repo.data.jobs.where((j) => j.isOpen).toList();

  List<Job> openJobsOf(String employerId) => openJobs.where((j) => j.employerId == employerId).toList();

  /// All posts by one employer (any status), newest first.
  List<Job> postsOf(String employerId) =>
      repo.data.jobs.where((j) => j.employerId == employerId).toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  /// Open jobs matching the filter. [viewer] is needed only for "best match first".
  List<Job> search(JobFilter f, {AppUser? viewer}) {
    final q = f.query.trim().toLowerCase();
    final jobs = openJobs.where((j) {
      final company = repo.userById(j.employerId)?.name ?? '';
      final haystack = [j.title, company, ...j.skills].join(' ').toLowerCase();
      return (q.isEmpty || haystack.contains(q)) &&
          (f.category.isEmpty || j.category == f.category) &&
          (f.type.isEmpty || j.type == f.type) &&
          (f.location.isEmpty || j.location == f.location);
    }).toList();

    if (f.bestMatchFirst && viewer != null && viewer.isStudent) {
      int score(Job j) => calculateMatch(viewer.studentProfile, j);
      jobs.sort((a, b) => score(b).compareTo(score(a)));
    } else {
      jobs.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }
    return jobs;
  }

  /// Who may open a job's detail page: anyone if it is open; otherwise only
  /// admins, the owner, and students who already applied.
  bool canView(Job job, AppUser? viewer) {
    if (job.isOpen) return true;
    if (viewer == null) return false;
    if (viewer.isAdmin || viewer.id == job.employerId) return true;
    return repo.data.applications.any((a) => a.jobId == job.id && a.studentId == viewer.id);
  }

  // ---- employer actions ----
  /// Create a post, or edit one ([editingJobId]). Either way it goes to admin review.
  void submit(JobDraft draft, {String? editingJobId}) {
    final employer = requireVerifiedEmail(UserRole.employer);
    if (draft.skills.isEmpty) throw const AppException('Please select at least one required skill.');
    if (draft.deadline.isBefore(today())) throw const AppException('Deadline must be today or later.');

    Job job;
    if (editingJobId != null) {
      job = repo.jobById(editingJobId) ?? (throw const AppException('Post not found.'));
      if (job.employerId != employer.id) throw const AppException('Not allowed.');
      job
        ..title = draft.title
        ..type = draft.type
        ..category = draft.category
        ..location = draft.location
        ..stipend = draft.stipend
        ..duration = draft.duration
        ..deadline = draft.deadline
        ..skills = draft.skills
        ..description = draft.description
        ..status = JobStatus.pending;
    } else {
      job = Job(
        id: newId('j'), employerId: employer.id, title: draft.title, type: draft.type, category: draft.category,
        skills: draft.skills, location: draft.location, stipend: draft.stipend, duration: draft.duration,
        deadline: draft.deadline, description: draft.description, createdAt: DateTime.now(),
      );
      repo.data.jobs.add(job);
    }
    _notifications.notifyAdmins(
      '${editingJobId != null ? 'Updated post' : 'New post'} "${job.title}" by ${employer.name} needs approval.',
      AppLink.admin,
    );
    repo.commit();
  }

  void close(String jobId) {
    final job = _ownedJob(jobId);
    if (job.status != JobStatus.approved) throw const AppException('Only live posts can be closed.');
    job.status = JobStatus.closed;
    repo.commit();
  }

  void reopen(String jobId) {
    final job = _ownedJob(jobId);
    if (job.status != JobStatus.closed || job.isExpired) throw const AppException('Edit the post (new deadline) to reopen it.');
    job.status = JobStatus.approved;
    repo.commit();
  }

  Job _ownedJob(String jobId) {
    final employer = requireUser(UserRole.employer);
    final job = repo.jobById(jobId);
    if (job == null || job.employerId != employer.id) throw const AppException('Not allowed.');
    return job;
  }

  // ---- reporting ----
  void report(String jobId, String reason, String note) {
    final user = requireUser();
    final job = repo.jobById(jobId) ?? (throw const AppException('Post not found.'));
    final alreadyReported =
        repo.data.reports.any((r) => r.jobId == jobId && r.reporterId == user.id && r.isOpen);
    if (alreadyReported) throw const AppException('You already reported this post.');

    repo.data.reports.insert(
      0,
      PostReport(
        id: newId('rp'), jobId: jobId, reporterId: user.id, reason: reason, note: note.trim(), createdAt: DateTime.now(),
      ),
    );
    _notifications.notifyAdmins('A post was reported: "${job.title}".', AppLink.admin);
    repo.commit();
  }
}
