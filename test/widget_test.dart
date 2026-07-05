import 'package:flutter_test/flutter_test.dart';

import 'package:spotify_app/core/utils/duration_formatter.dart';

void main() {
  test('formatDurationMs formats ms to M:SS', () {
    expect(formatDurationMs(125000), '2:05');
    expect(formatDurationMs(0), '0:00');
  });
}
