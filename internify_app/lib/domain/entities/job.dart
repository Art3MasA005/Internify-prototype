import '../../core/formatters.dart';
import '../../core/json.dart';

enum JobStatus { pending, approved, rejected, closed }

/// An internship or job post.
class Job {
  Job({
    required this.id,
    required this.employerId,
    required this.title,
    required this.type,
    required this.category,
    required this.skills,
    required this.location,
    required this.stipend,
    required this.duration,
    required this.deadline,
    required this.description,
    required this.createdAt,
    this.status = JobStatus.pending,
  });

  final String id;
  final String employerId;
  String title, type, category, location, stipend, duration, description;
  List<String> skills;

  /// Last day to apply (date only).
  DateTime deadline;
  JobStatus status;
  final DateTime createdAt;

  bool get isExpired => deadline.isBefore(today());

  /// Visible to students and open for applications.
  bool get isOpen => status == JobStatus.approved && !isExpired;

  factory Job.fromJson(Json j) => Job(
        id: j['id'] as String,
        employerId: j['employerId'] as String,
        title: j['title'] as String,
        type: j['type'] as String,
        category: j['category'] as String,
        skills: (j['skills'] as List).cast<String>().toList(),
        location: j['location'] as String,
        stipend: j['stipend'] as String,
        duration: j['duration'] as String,
        deadline: DateTime.parse(j['deadline'] as String),
        description: j['description'] as String,
        createdAt: dateFromMs(j['createdAt']),
        status: JobStatus.values.byName(j['status'] as String),
      );

  Json toJson() => {
        'id': id, 'employerId': employerId, 'title': title, 'type': type, 'category': category,
        'skills': skills, 'location': location, 'stipend': stipend, 'duration': duration,
        'deadline': isoDate(deadline), 'description': description,
        'createdAt': createdAt.millisecondsSinceEpoch, 'status': status.name,
      };
}
