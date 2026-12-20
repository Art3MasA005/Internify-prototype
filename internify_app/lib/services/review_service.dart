import '../core/errors.dart';
import '../core/ids.dart';
import '../domain/entities/notification.dart';
import '../domain/entities/review.dart';
import 'notification_service.dart';
import 'service_base.dart';

/// Average star rating and how many reviews it is based on.
class Rating {
  const Rating(this.average, this.count);
  final double average;
  final int count;

  String get averageText => average.toStringAsFixed(1);
}

class ReviewService extends Service {
  ReviewService(super.repo, this._notifications);

  final NotificationService _notifications;

  List<Review> reviewsFor(String userId) =>
      repo.data.reviews.where((r) => r.toId == userId).toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  Rating? ratingFor(String userId) {
    final reviews = repo.data.reviews.where((r) => r.toId == userId).toList();
    if (reviews.isEmpty) return null;
    final total = reviews.fold<int>(0, (sum, r) => sum + r.stars);
    return Rating(total / reviews.length, reviews.length);
  }

  bool hasReviewed(String applicationId, String fromId) =>
      repo.data.reviews.any((r) => r.applicationId == applicationId && r.fromId == fromId);

  void rate({required String applicationId, required String toId, required int stars, String comment = ''}) {
    final from = requireUser();
    if (stars < 1 || stars > 5) throw const AppException('Please choose 1–5 stars.');
    if (hasReviewed(applicationId, from.id)) throw const AppException('You already rated this.');

    repo.data.reviews.add(
      Review(
        id: newId('r'), fromId: from.id, toId: toId, applicationId: applicationId, stars: stars,
        comment: comment.trim(), createdAt: DateTime.now(),
      ),
    );
    _notifications.notify(repo.userById(toId)!, '${from.name} rated you $stars★.', AppLink.profile);
    repo.commit();
  }
}
