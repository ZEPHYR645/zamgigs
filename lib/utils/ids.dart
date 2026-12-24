import 'dart:math';

final _secure = Random.secure();

/// Random key sent with a message. A retry sends the same key, so the database
/// keeps one copy even when the network drops the first answer.
String newIdempotencyKey() {
  final buffer = StringBuffer();
  for (var i = 0; i < 16; i++) {
    buffer.write(_secure.nextInt(256).toRadixString(16).padLeft(2, '0'));
  }
  return buffer.toString();
}
