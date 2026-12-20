import '../../core/json.dart';

enum ReportStatus { open, dismissed, actioned }

/// A user's complaint about a job post, reviewed by an admin.
class PostReport {
  PostReport({
    required this.id,
    required this.jobId,
    required this.reporterId,
    required this.reason,
    required this.note,
    required this.createdAt,
    this.status = ReportStatus.open,
  });

  final String id, jobId, reporterId, reason, note;
  final DateTime createdAt;
  ReportStatus status;

  bool get isOpen => status == ReportStatus.open;

  factory PostReport.fromJson(Json j) => PostReport(
        id: j['id'] as String,
        jobId: j['jobId'] as String,
        reporterId: j['reporterId'] as String,
        reason: j['reason'] as String,
        note: j['note'] as String,
        createdAt: dateFromMs(j['createdAt']),
        status: ReportStatus.values.byName(j['status'] as String),
      );

  Json toJson() => {
        'id': id, 'jobId': jobId, 'reporterId': reporterId, 'reason': reason, 'note': note,
        'createdAt': createdAt.millisecondsSinceEpoch, 'status': status.name,
      };
}
