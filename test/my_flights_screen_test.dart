import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flight_delay_tracker/models/flight_query.dart';
import 'package:flight_delay_tracker/ui/my_flights_screen.dart';
import 'package:flight_delay_tracker/viewmodels/flight_delay_builder.dart';
import 'package:flight_delay_tracker/viewmodels/saved_flights_vm.dart';

// Widget test for the swipe to remove gesture

late SavedFlightsVM savedList;

Widget createMyFlightsScreen() => ChangeNotifierProvider<SavedFlightsVM>(
      create: (context) {
        savedList = SavedFlightsVM();
        return savedList;
      },
      child: const MaterialApp(
        home: MyFlightsScreen(),
      ),
    );

// Fligth we are working with
const ewrToPit = FlightQuery(flightNumber: 'UA4474', from: 'EWR', to: 'PIT');

void main() {
  group('My Flights Page Widget Tests', () {
    testWidgets('Testing swipe to remove and undo', (tester) async {
      await tester.pumpWidget(createMyFlightsScreen());
      savedList.save(ewrToPit);
      await tester.pumpAndSettle();

      // saved flights in the list
      expect(find.text(queryLabel(ewrToPit)), findsOneWidget);

      // swipe left
      await tester.drag(
          find.text(queryLabel(ewrToPit)), const Offset(-500, 0));
      await tester.pumpAndSettle();

      // gone, undo button
      expect(find.text(queryLabel(ewrToPit)), findsNothing);
      expect(find.text('Removed ${queryLabel(ewrToPit)}'), findsOneWidget);

      // undo brings it back
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(find.text(queryLabel(ewrToPit)), findsOneWidget);
    });
  });
}