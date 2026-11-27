import 'package:curveshot/core/math/geometry.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('point to segment', () {
    expect(pointSegmentDistSq(0, 1, -1, 0, 1, 0), closeTo(1, 1e-12));
    expect(pointSegmentDistSq(3, 0, -1, 0, 1, 0), closeTo(4, 1e-12));
  });

  test('segment to segment', () {
    expect(segmentSegmentDistSq(0, 0, 2, 2, 0, 2, 2, 0), 0);
    expect(segmentSegmentDistSq(0, 0, 1, 0, 0, 3, 1, 3), closeTo(9, 1e-12));
  });

  test('segment to rect', () {
    // Passes straight through.
    expect(segmentRectDistSq(-5, 5, 15, 5, 0, 0, 10, 10), 0);
    // Fully inside.
    expect(segmentRectDistSq(2, 2, 3, 3, 0, 0, 10, 10), 0);
    // Above the rect.
    expect(segmentRectDistSq(0, -4, 10, -4, 0, 0, 10, 10), closeTo(16, 1e-12));
    // Diagonal near a corner.
    expect(segmentRectDistSq(13, 0, 13, 20, 0, 0, 10, 10), closeTo(9, 1e-12));
  });
}
