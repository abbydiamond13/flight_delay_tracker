import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'motion.dart';
import '../models/flight_query.dart';
import '../viewmodels/flight_delay_builder.dart';
import '../viewmodels/saved_flights_vm.dart';

// Adapted from Pinkesh Darji's flutter_drag_and_drop example
// (basic_drag_drop.dart), provided in the course materials:
// https://github.com/pinkeshdarji/flutter_drag_and_drop

// Drags the flight card into the saved area

class FlightDragChip extends StatelessWidget {
  const FlightDragChip({super.key, required this.query});

  final FlightQuery query;

  @override
  Widget build(BuildContext context) {
    final saved = context.watch<SavedFlightsVM>().isSaved(query);
    final chip = _chip(context, saved: saved);

    // Draggable entity
    return Draggable<FlightQuery>(
      data: query,

      // an already saved flight can't be dragged again
      maxSimultaneousDrags: saved ? 0 : 1,

      child: chip,

      // What follows your finger as you drag
      feedback: Material(
        elevation: 6,
        borderRadius: BorderRadius.circular(12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: _chip(context, saved: saved),
        ),
      ),

      // faded copy left behind
      childWhenDragging: Opacity(opacity: 0.4, child: chip),
    );
  }

  // card itself, and a hint about what to do
  Widget _chip(BuildContext context, {required bool saved}) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onPrimaryContainer;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(saved ? Icons.bookmark : Icons.drag_indicator, color: color),
          const SizedBox(width: 12),
          Flexible(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  queryLabel(query),
                  style: theme.textTheme.titleMedium?.copyWith(color: color),
                ),
                Text(
                  saved ? 'Saved to My Flights' : 'Drag down to save',
                  style: theme.textTheme.bodySmall?.copyWith(color: color),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// where the user drops it

class SaveDropZone extends StatelessWidget {
  const SaveDropZone({super.key, required this.query});

  final FlightQuery query;

  //save flight and show a message
  void _save(BuildContext context, FlightQuery flight) {
    final added = context.read<SavedFlightsVM>().save(flight);
    final messenger = ScaffoldMessenger.of(context);
    messenger.removeCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(added ? 'Saved ${queryLabel(flight)}' : 'Already saved'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final saved = context.watch<SavedFlightsVM>().isSaved(query);
    final theme = Theme.of(context);
    return DragTarget<FlightQuery>(
      // decide whether to accept the drop
      onWillAcceptWithDetails: (details) =>
          !context.read<SavedFlightsVM>().isSaved(details.data),

      onAcceptWithDetails: (details) => _save(context, details.data),

      builder: (context, candidates, rejected) {
        // true if something is being held over the zone
        final hovering = candidates.isNotEmpty;

        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            // changes color when it's able to be dropped
            child: AnimatedContainer(
              duration: motionDuration(
                context,
                const Duration(milliseconds: 250),
              ),
              curve: Curves.easeOut,
              padding: EdgeInsets.symmetric(
                horizontal: 16,
                vertical: hovering ? 28 : 16,
              ),
              decoration: BoxDecoration(
                color: hovering
                    ? theme.colorScheme.primaryContainer
                    : theme.colorScheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: hovering
                      ? theme.colorScheme.primary
                      : theme.colorScheme.outlineVariant,
                  width: 2,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    saved ? Icons.bookmark : Icons.bookmark_add_outlined,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Text(
                      saved
                          ? 'Saved to My Flights'
                          : hovering
                          ? 'Let go to save'
                          : 'Drop here',
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
