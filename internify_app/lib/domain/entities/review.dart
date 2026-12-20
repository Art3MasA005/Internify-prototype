import '../../core/json.dart';

/// A 1–5 star rating one user gives another after an accepted application.
class Review {
  Review({
    required this.id,
    required this.fromId,
    required this.toId,
    required this.applicationId,
    required this.stars,
    required this.comment,
    required this.createdAt,
  });

  final String id, fromId, toId, applicationId, comment;
  final int stars;
  final DateTime createdAt;

  factory Review.fromJson(Json j) => Review(
        id: j['id'] as String,
        fromId: j['fromId'] as String,
        toId: j['toId'] as String,
        applicationId: j['applicationId'] as String,
        stars: j['stars'] as int,
        comment: j['comment'] as String,
        createdAt: dateFromMs(j['createdAt']),
      );

  Json toJson() => {
        'id': id, 'fromId': fromId, 'toId': toId, 'applicationId': applicationId,
        'stars': stars, 'comment': comment, 'createdAt': createdAt.millisecondsSinceEpoch,
      };
}
