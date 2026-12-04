import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/flight_query.dart';
import '../viewmodels/flight_delay_builder.dart';
import '../viewmodels/flight_search_vm.dart';
import '../viewmodels/saved_flights_vm.dart';
import 'detail_screen.dart';

// List of the delayed flights
class MyFlightsScreen extends StatelessWidget {
  const MyFlightsScreen({super.key});

  // Run the search and open the flight
  void _open(BuildContext context, FlightQuery flight) {
    context.read<FlightSearchVM>().searchQuery(flight);
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const DetailScreen()),
    );
  }

  //remove flight and show undo
  void _remove(BuildContext context, FlightQuery flight) {
    final vm = context.read<SavedFlightsVM>();
    vm.remove(flight);

    final messenger = ScaffoldMessenger.of(context);
    messenger.removeCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text('Removed ${queryLabel(flight)}'),
        action: SnackBarAction(label: 'Undo', onPressed: vm.undoRemove),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SavedFlightsVM>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('My Flights')),
      body: SafeArea(
        child: vm.isEmpty
            // Empty state - how to save a flight
            // (incorporates gestures)
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.bookmark_border,
                        size: 48,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'No saved flights yet',
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "Open a flight's details and drag it to My Flights "
                        'to save it here.',
                        style: theme.textTheme.bodyMedium,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              )
            // The saved flights, newest first.
            : ListView.separated(
                itemCount: vm.flights.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (context, i) {
                  final flight = vm.flights[i];
                  return Dismissible(
                    key: ValueKey(flight),
                    direction: DismissDirection.endToStart,
                    // red background with a trash icon while swiping
                    background: Container(
                      color: theme.colorScheme.error,
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Icon(
                        Icons.delete,
                        color: theme.colorScheme.onError,
                      ),
                    ),
                    onDismissed: (_) => _remove(context, flight),
                    child: ListTile(
                      leading: const Icon(Icons.flight),
                      // e.g. "UA4474 · EWR → PIT"
                      title: Text(queryLabel(flight)),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _open(context, flight),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
