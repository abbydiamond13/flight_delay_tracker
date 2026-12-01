import '../models/flight_query.dart';

//Display-ready data for the future flight detail screen. All the math for displaying
//and formatting happens in the VM layer. There are three classes here showing what I want 
//to display in the app. Based on MP3s PositionRow. 

// How good/bad a delay is. Will correspond to a color later down the road.
enum DelaySeverity { early, onTime, minor, moderate, severe }

// One bar in the "how late was it?" chart.
class DelayBarRow {
  final String rangeLabel;
  final int count;
  final double fraction;
  final String percentLabel;
  final DelaySeverity severity; // picks the bar's color

  const DelayBarRow({
    required this.rangeLabel,
    required this.count,
    required this.fraction,
    required this.percentLabel,
    required this.severity,
  });
}

// Everything shown for one end of the trip (i.e. "Leaving EWR")
class AirportDelayCard {
  final String airportCode; // "EWR"
  final String titleLabel; // "Leaving EWR"
  final String medianLabel; // "15 min late" 
  final DelaySeverity medianSeverity; // picks the color of medianLabel
  final double onTimeFraction; // i.e. 0.6
  final String onTimeLabel; // "60% on time"
  final String sampleLabel; // "Based on x amount of flights from x date - x date"
  final bool isStale; // if the data is >2 months old (old route)
  final List<DelayBarRow> bars; // chart

  final String semanticsLabel;

  const AirportDelayCard({
    required this.airportCode,
    required this.titleLabel,
    required this.medianLabel,
    required this.medianSeverity,
    required this.onTimeFraction,
    required this.onTimeLabel,
    required this.sampleLabel,
    required this.isStale,
    required this.bars,
    required this.semanticsLabel,
  });
}

// Everything on the flight detail screen.
class FlightDelayDetails {
  final FlightQuery query; //the search that produced this and then saved it
  final String flightNumberLabel;
  final String routeLabel;
  final String headlineLabel; // "Usually on time/late"
  final String summaryLabel; // e.g. "Usually leaves a bit late but..."
  final AirportDelayCard? departure; // null if there's no departure data
  final AirportDelayCard? arrival; // null if there's no arrival data
  final List<String> notes; // any warnings (i.e. no recent data)

  const FlightDelayDetails({
    required this.query,
    required this.flightNumberLabel,
    required this.routeLabel,
    required this.headlineLabel,
    required this.summaryLabel,
    required this.departure,
    required this.arrival,
    required this.notes,
  });
}