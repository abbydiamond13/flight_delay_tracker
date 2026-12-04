import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'save_flight_drag.dart';
import '../viewmodels/flight_delay_rows.dart';
import '../viewmodels/flight_search_vm.dart';
import 'motion.dart';

//Delay details for the flight that was saerch. Takes the formatted values
//from the VM and lays them out.

class DetailScreen extends StatelessWidget {
  const DetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // show the result the VM made
    final vm = context.watch<FlightSearchVM>();
    final details = vm.result;
    final theme = Theme.of(context);

    // Loading: a saved flight was opened and its search is still running.
    if (vm.busy) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    // No result: show the error or empty message, or a default.
    if (details == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  vm.error ??
                      vm.emptyMessage ??
                      'Search for a flight to see its details.',
                  textAlign: TextAlign.center,
                ),
                // Error only: let the user try the same search again.
                if (vm.error != null) ...[
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: () => context.read<FlightSearchVM>().retry(),
                    child: const Text('Try again'),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(details.flightNumberLabel)),
      bottomNavigationBar: SaveDropZone(query: details.query),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                FlightDragChip(query: details.query),
                const SizedBox(height: 16),

                // overview
                Text(details.routeLabel, style: theme.textTheme.headlineSmall),
                const SizedBox(height: 4),
                Text(
                  details.headlineLabel,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(details.summaryLabel, style: theme.textTheme.bodyLarge),

                // any warnings
                for (final note in details.notes) ...[
                  const SizedBox(height: 8),
                  Text(
                    note,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ],
                const SizedBox(height: 16),

                // responsive layout
                LayoutBuilder(
                  builder: (context, constraints) {
                    final cards = [
                      if (details.departure != null)
                        _AirportCard(card: details.departure!),
                      if (details.arrival != null)
                        _AirportCard(card: details.arrival!),
                    ];

                    if (constraints.maxWidth >= 600 && cards.length == 2) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: cards[0]),
                          const SizedBox(width: 12),
                          Expanded(child: cards[1]),
                        ],
                      );
                    }
                    return Column(
                      children: [
                        for (final card in cards) ...[
                          card,
                          const SizedBox(height: 12),
                        ],
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// color for the severity chart
Color severityColor(DelaySeverity severity) {
  switch (severity) {
    case DelaySeverity.early:
      return Colors.blue.shade700;
    case DelaySeverity.onTime:
      return Colors.green.shade700;
    case DelaySeverity.minor:
      return Colors.orange.shade800;
    case DelaySeverity.moderate:
      return Colors.deepOrange.shade700;
    case DelaySeverity.severe:
      return Colors.red.shade800;
  }
}

// the airport cards
class _AirportCard extends StatelessWidget {
  const _AirportCard({required this.card});

  final AirportDelayCard card;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(card.titleLabel, style: theme.textTheme.titleLarge),
            const SizedBox(height: 12),

            // ring and the typical delay
            Row(
              children: [
                _OnTimeRing(fraction: card.onTimeFraction),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        card.onTimeLabel,
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Typically ${card.medianLabel.toLowerCase()}',
                        style: theme.textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // bar chart
            for (final bar in card.bars) _DelayBar(bar: bar),

            const SizedBox(height: 8),
            Text(
              card.sampleLabel,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// circle with on time percentage
class _OnTimeRing extends StatelessWidget {
  const _OnTimeRing({required this.fraction});

  final double fraction; // percentage

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: 72,
      height: 72,
      // counts from 0 up to fraction. it plays the first time it's built,
      // so it runs every time the screen opens
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: fraction),
        duration: motionDuration(context, const Duration(milliseconds: 500)),
        curve: Curves.easeOutCubic, // fast start, gentle stop (not linear)
        builder: (context, value, _) => CircularProgressIndicator(
          value: value,
          strokeWidth: 8,
          backgroundColor: theme.colorScheme.surfaceContainerHighest,
          color: Colors.green.shade700,
        ),
      ),
    );
  }
}

// a row of the chart
class _DelayBar extends StatelessWidget {
  const _DelayBar({required this.bar});

  final DelayBarRow bar;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(bar.rangeLabel, style: theme.textTheme.bodyMedium),
              ),
              Text(bar.percentLabel, style: theme.textTheme.bodyMedium),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: Container(
              height: 8,
              color: theme.colorScheme.surfaceContainerHighest,
              alignment: Alignment.centerLeft,
              // bar grows from 0 to its width when the screen opens
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: bar.fraction),
                duration: motionDuration(
                  context,
                  const Duration(milliseconds: 400),
                ),
                curve: Curves.easeOut,
                builder: (context, value, child) => FractionallySizedBox(
                  widthFactor: value,
                  heightFactor: 1,
                  child: child,
                ),
                child: Container(color: severityColor(bar.severity)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
