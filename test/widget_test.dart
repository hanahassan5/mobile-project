import 'package:flutter_test/flutter_test.dart';
import 'package:smart_campus/main.dart';

void main() {
  test('weather JSON is converted into a model', () {
    final weather = Weather.fromJson({
      'current': {'temperature_2m': 23.5, 'wind_speed_10m': 8},
    });
    expect(weather.temperature, 23.5);
    expect(weather.wind, 8);
  });
  testWidgets('setup screen explains that Firebase is required', (
    tester,
  ) async {
    await tester.pumpWidget(const SetupApp());
    expect(find.textContaining('Firebase setup is required'), findsOneWidget);
  });
}
