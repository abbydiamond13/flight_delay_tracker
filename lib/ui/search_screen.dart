import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'motion.dart';
import '../viewmodels/flight_delay_rows.dart';
import '../viewmodels/flight_search_vm.dart';
import 'detail_screen.dart';

//The search screen - type a flight number/route and see the result
//Based on the MP3 HomeScreen. Watched the VM to show state.

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  // what is typed in each box
  final _flightController = TextEditingController();
  final _fromController = TextEditingController();
  final _toController = TextEditingController();

  @override
  void dispose() {
    _flightController.dispose();
    _fromController.dispose();
    _toController.dispose();
    super.dispose();
  }

  //Sends the text to the VM, checks in, runs the search, and updates the state
  void _search() {
    FocusScope.of(context).unfocus();
    context.read<FlightSearchVM>().search(
      _flightController.text,
      from: _fromController.text,
      to: _toController.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Rebuild when VM calls notify listeners
    final vm = context.watch<FlightSearchVM>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Flight delays')),
      body: SafeArea(
        // responsive layour
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            // scrolling list
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'See how often a flight runs late, based on its recent '
                  'history.',
                  style: theme.textTheme.bodyLarge,
                ),
                const SizedBox(height: 16),

                // flight number.
                TextField(
                  controller: _flightController,
                  decoration: const InputDecoration(
                    labelText: 'Flight number',
                    border: OutlineInputBorder(),
                  ),
                  textCapitalization: TextCapitalization.characters,
                  autocorrect: false,
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: 12),

                // from and to boxes
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _fromController,
                        decoration: const InputDecoration(
                          labelText: 'From',
                          helperText: 'Use 3 letter airport code, Optional',
                          helperMaxLines: 2,
                          border: OutlineInputBorder(),
                        ),
                        textCapitalization: TextCapitalization.characters,
                        autocorrect: false,
                        textInputAction: TextInputAction.next,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _toController,
                        decoration: const InputDecoration(
                          labelText: 'To',
                          helperText: 'Use 3 letter airport code, Optional',
                          helperMaxLines: 2,
                          border: OutlineInputBorder(),
                        ),
                        textCapitalization: TextCapitalization.characters,
                        autocorrect: false,
                        // run search when pressed return
                        textInputAction: TextInputAction.search,
                        onSubmitted: (_) => _search(),
                      ),
                    ),
                  ],
                ),

                // error with what was inputted
                if (vm.inputError != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    vm.inputError!,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ],
                const SizedBox(height: 16),

                // can't press button if search is running
                FilledButton.icon(
                  onPressed: vm.busy ? null : _search,
                  icon: const Icon(Icons.search),
                  label: const Text('Check delays'),
                ),
                const SizedBox(height: 24),

                // fades between states
                AnimatedSwitcher(
                  duration: motionDuration(
                    context,
                    const Duration(milliseconds: 250),
                  ),
                  switchInCurve: Curves.easeOut,
                  switchOutCurve: Curves.easeIn,
                  // keeps the result card full width while fading
                  layoutBuilder: (current, previous) => Stack(
                    alignment: Alignment.topCenter,
                    fit: StackFit.passthrough,
                    children: [...previous, if (current != null) current],
                  ),
                  // key tells when the state changes
                  child: KeyedSubtree(
                    key: ValueKey(_stateName(vm)),
                    child: _buildResult(vm),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // a name for each state, so AnimatedSwitcher knows when to fade
  String _stateName(FlightSearchVM vm) {
    if (vm.busy) return 'loading';
    if (vm.error != null) return 'error';
    if (vm.emptyMessage != null) return 'empty';
    if (vm.result != null) return 'loaded';
    return 'start';
  }

  // pick what to show based on state
  Widget _buildResult(FlightSearchVM vm) {
    // Loading
    if (vm.busy) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    // Error (try again)
    if (vm.error != null) {
      return _MessageState(
        icon: Icons.cloud_off,
        title: "Couldn't load delays",
        message: vm.error!,
        actionLabel: 'Try again',
        onAction: () => context.read<FlightSearchVM>().retry(),
      );
    }

    // Empty (no data))
    if (vm.emptyMessage != null) {
      return _MessageState(
        icon: Icons.search_off,
        title: 'No delay history',
        message:
            '${vm.emptyMessage!} Check the flight number, or leave '
            'From and To blank to see any route.',
      );
    }

    // Loaded
    final result = vm.result;
    if (result != null) return _ResultSummary(details: result);

    // Nothign searched yet
    return const _MessageState(
      icon: Icons.flight_takeoff,
      title: 'Check a flight',
      message:
          'Enter a flight number, like UA4474. Add airports to look at '
          'one route.',
    );
  }
}

// icon, title, and buttons
class _MessageState extends StatelessWidget {
  const _MessageState({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Icon(icon, size: 48, color: theme.colorScheme.primary),
        const SizedBox(height: 12),
        Text(
          title,
          style: theme.textTheme.titleMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 4),
        Text(
          message,
          style: theme.textTheme.bodyMedium,
          textAlign: TextAlign.center,
        ),
        if (actionLabel != null) ...[
          const SizedBox(height: 12),
          OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
        ],
      ],
    );
  }
}

// summary of the result, tap to open detail screen
class _ResultSummary extends StatelessWidget {
  const _ResultSummary({required this.details});

  final FlightDelayDetails details;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const DetailScreen()),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${details.flightNumberLabel}  ${details.routeLabel}',
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: 4),
              Text(
                details.headlineLabel,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: 8),
              Text(details.summaryLabel, style: theme.textTheme.bodyMedium),

              // On time numbers for each end up the trip
              const SizedBox(height: 8),
              if (details.departure != null)
                Text(
                  '${details.departure!.titleLabel}: '
                  '${details.departure!.onTimeLabel}',
                  style: theme.textTheme.bodyMedium,
                ),
              if (details.arrival != null)
                Text(
                  '${details.arrival!.titleLabel}: '
                  '${details.arrival!.onTimeLabel}',
                  style: theme.textTheme.bodyMedium,
                ),

              // Warnings
              for (final note in details.notes) ...[
                const SizedBox(height: 8),
                Text(
                  note,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    'See details',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  Icon(Icons.chevron_right, color: theme.colorScheme.primary),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
