/// A decoded JSON object.
typedef Json = Map<String, dynamic>;

DateTime dateFromMs(Object? ms) => DateTime.fromMillisecondsSinceEpoch(ms as int);
