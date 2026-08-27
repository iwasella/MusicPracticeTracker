import 'package:flutter_test/flutter_test.dart';
import 'package:practice_log/main.dart';

void main() {
  test('PracticeEntry round-trips through JSON', () {
    final entry = PracticeEntry(
      minutes: 45,
      activity: 'Major scales',
      createdAt: DateTime.utc(2026, 8, 27),
    );
    final restored = PracticeEntry.fromJson(entry.toJson());
    expect(restored.minutes, 45);
    expect(restored.activity, 'Major scales');
    expect(restored.createdAt, DateTime.utc(2026, 8, 27));
  });
}
