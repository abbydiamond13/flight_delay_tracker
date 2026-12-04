import 'package:material_ui/material_ui.dart';
import 'search_screen.dart';
import 'package:provider/provider.dart';
import '../viewmodels/saved_flights_vm.dart';
import 'my_flights_screen.dart';


// main screen - bottom bar to switch between the screens
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

//which tab is showing
class _HomeScreenState extends State<HomeScreen> {
  var _tab = 0;

  @override
  Widget build(BuildContext context) {
    // how many flights are saved
    final savedCount = context.watch<SavedFlightsVM>().flights.length;

    return Scaffold(
      // keeps both screens alive so things don't get unsaved
      body: IndexedStack(
        index: _tab,
        children: const [SearchScreen(), MyFlightsScreen()],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.search),
            label: 'Search',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: savedCount > 0,
              label: Text('$savedCount'),
              child: const Icon(Icons.bookmark_border),
            ),
            selectedIcon: Badge(
              isLabelVisible: savedCount > 0,
              label: Text('$savedCount'),
              child: const Icon(Icons.bookmark),
            ),
            label: 'My Flights',
          ),
        ],
      ),
    );
  }
}