import '../../core/json.dart';

enum MessageChannel { email, sms }

/// A simulated email or SMS. There is no real gateway yet, so everything the
/// system "sends" is stored here and shown in the Demo inbox screen.
class OutboxMessage {
  OutboxMessage({
    required this.id,
    required this.channel,
    required this.to,
    required this.subject,
    required this.text,
    required this.link,
    required this.createdAt,
  });

  final String id, to, subject, text, link;
  final MessageChannel channel;
  final DateTime createdAt;

  bool get isSms => channel == MessageChannel.sms;

  factory OutboxMessage.fromJson(Json j) => OutboxMessage(
        id: j['id'] as String,
        channel: MessageChannel.values.byName(j['channel'] as String),
        to: j['to'] as String,
        subject: j['subject'] as String,
        text: j['text'] as String,
        link: j['link'] as String,
        createdAt: dateFromMs(j['createdAt']),
      );

  Json toJson() => {
        'id': id, 'channel': channel.name, 'to': to, 'subject': subject, 'text': text,
        'link': link, 'createdAt': createdAt.millisecondsSinceEpoch,
      };
}
