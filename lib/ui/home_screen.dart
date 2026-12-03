import 'package:material_ui/material_ui.dart';
import '../config.dart';

// fake placeholde home screen so we can test
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Flight Delay Tracker')),
      body: Center(
        child: Text(
          useMockData ? 'Running with mock data' : 'Running with the live API',
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ),
    );
  }
}