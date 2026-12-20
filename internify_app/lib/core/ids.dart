import 'dart:math';

final _random = Random();

/// Short random id with a readable prefix, e.g. `a4k9x2q`.
String newId(String prefix) => prefix + List.generate(7, (_) => _random.nextInt(36).toRadixString(36)).join();
