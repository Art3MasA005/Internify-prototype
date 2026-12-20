import '../domain/entities/job.dart';
import '../domain/entities/user.dart';
import '../domain/match_calculator.dart';
import 'service_base.dart';

/// A job together with how well it fits one student.
class Recommendation {
  const Recommendation(this.job, this.score);
  final Job job;
  final int score;
}

class RecommendationService extends Service {
  RecommendationService(super.repo);

  int matchFor(AppUser student, Job job) => calculateMatch(student.studentProfile, job);

  /// Open jobs worth showing to this student: good match, not applied yet, best first.
  List<Recommendation> forStudent(AppUser student) {
    final appliedJobIds = repo.data.applications.where((a) => a.studentId == student.id).map((a) => a.jobId).toSet();
    return repo.data.jobs
        .where((j) => j.isOpen && !appliedJobIds.contains(j.id))
        .map((j) => Recommendation(j, matchFor(student, j)))
        .where((r) => isGoodMatch(r.score))
        .toList()
      ..sort((a, b) => b.score.compareTo(a.score));
  }
}
