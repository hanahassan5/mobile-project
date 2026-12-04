import 'package:flutter_test/flutter_test.dart';
import 'package:smart_campus/main.dart';

void main() {
  test('courses follow the credit limit and catalogue rules', () {
    expect(courses.length, 12);
    expect(courses.where((c) => c.credits == 3).length, 10);
    expect(courses.where((c) => c.credits == 2).length, 2);
    expect(canAddCourse(14, courses.first), isTrue);
    expect(canAddCourse(15, courses.first), isFalse);
    expect(canAddCourse(15, courses.last), isTrue);
  });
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
