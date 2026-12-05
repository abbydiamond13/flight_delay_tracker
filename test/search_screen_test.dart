import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flight_delay_tracker/models/flight_delay_stats.dart';
import 'package:flight_delay_tracker/services/flight_delay_source.dart';
import 'package:flight_delay_tracker/ui/search_screen.dart';
import 'package:flight_delay_tracker/viewmodels/flight_search_vm.dart';

// Widget tests for the search screens error and empty states.

//fake data again
class FakeSource implements FlightDelaySource {
  FakeSource(this.handler);

  final Future<FlightDelayStats> Function(String flightNumber) handler;

  @override
  Future<FlightDelayStats> fetchDelays(String flightNumber) =>
      handler(flightNumber);
}

Widget createSearchScreen(FakeSource source) =>
    ChangeNotifierProvider<FlightSearchVM>(
      create: (context) => FlightSearchVM(source),
      child: const MaterialApp(
        home: SearchScreen(),
      ),
    );

// type a fliht number and press search
Future<void> searchFor(WidgetTester tester, String flightNumber) async {
  await tester.enterText(find.byType(TextField).first, flightNumber);
  await tester.tap(find.text('Check delays'));
  await tester.pumpAndSettle();
}

void main() {
  group('Search Page Widget Tests', () {
    testWidgets('Testing the error state', (tester) async {
      // API that always fails
      await tester.pumpWidget(createSearchScreen(FakeSource(
          (_) async => throw const FlightDelayException('No internet.'))));

      await searchFor(tester, 'UA4474');

      expect(find.text("Couldn't load delays"), findsOneWidget);
      expect(find.text('No internet.'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
    });

    testWidgets('Testing the empty state', (tester) async {
      // API with no data
      await tester.pumpWidget(createSearchScreen(
          FakeSource((n) async => throw NoDelayDataException(n))));

      await searchFor(tester, 'UA9999');

      expect(find.text('No delay history'), findsOneWidget);
      expect(find.text("Couldn't load delays"), findsNothing);
    });
  });
}