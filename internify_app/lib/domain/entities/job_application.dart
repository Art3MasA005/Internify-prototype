import '../../core/json.dart';

enum ApplicationStatus {
  applied('Applied'),
  shortlisted('Shortlisted'),
  accepted('Accepted'),
  rejected('Rejected');

  const ApplicationStatus(this.label);
  final String label;
}

/// A student's application to a job.
class JobApplication {
  JobApplication({
    required this.id,
    required this.jobId,
    required this.studentId,
    required this.cover,
    required this.createdAt,
    this.status = ApplicationStatus.applied,
  });

  final String id, jobId, studentId;
  final String cover;
  final DateTime createdAt;
  ApplicationStatus status;

  /// Still in play: the employer has not decided yet.
  bool get isPending => status == ApplicationStatus.applied || status == ApplicationStatus.shortlisted;

  factory JobApplication.fromJson(Json j) => JobApplication(
        id: j['id'] as String,
        jobId: j['jobId'] as String,
        studentId: j['studentId'] as String,
        cover: j['cover'] as String,
        createdAt: dateFromMs(j['createdAt']),
        status: ApplicationStatus.values.byName(j['status'] as String),
      );

  Json toJson() => {
        'id': id, 'jobId': jobId, 'studentId': studentId, 'cover': cover,
        'createdAt': createdAt.millisecondsSinceEpoch, 'status': status.name,
      };
}
