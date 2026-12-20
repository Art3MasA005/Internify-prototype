import '../core/constants.dart';
import 'entities/job.dart';
import 'entities/user.dart';

/// Rule-based recommendation score (version 1). Pure logic, no Flutter or storage.
///
/// score = 60% skill overlap + 25% preferred category + 15% location fit
int calculateMatch(StudentProfile student, Job job) {
  final mine = student.skills.map((s) => s.toLowerCase()).toSet();
  final skillOverlap =
      job.skills.isEmpty ? 0.0 : job.skills.where((s) => mine.contains(s.toLowerCase())).length / job.skills.length;
  final categoryFit = student.categories.contains(job.category) ? 1.0 : 0.0;
  final locationFit = (job.location == 'Remote' || job.location == student.location) ? 1.0 : 0.0;
  return ((0.6 * skillOverlap + 0.25 * categoryFit + 0.15 * locationFit) * 100).round();
}

/// Good enough to recommend / notify about.
bool isGoodMatch(int score) => score >= kMatchThreshold;
