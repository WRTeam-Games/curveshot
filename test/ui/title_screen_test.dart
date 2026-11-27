import 'package:curveshot/app/app.dart';
import 'package:curveshot/services/audio_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('title screen shows the name and Play', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          audioServiceProvider.overrideWithValue(const SilentAudioService()),
        ],
        child: const CurveShotApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('CurveShot'), findsOneWidget);
    expect(find.text('PLAY'), findsOneWidget);
  });
}
