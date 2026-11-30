import 'dart:convert';
import '../models/flight_delay_stats.dart';

//Adding an interface so the app works both with the real API data or the mock data. Need to use mock
//data so the API limit doesn't get reached 
abstract interface class FlightDelaySource {
  //delay stats for a particular flight number
  Future<FlightDelayStats> fetchDelays(String flightNumber);
}
// Error catching
class FlightDelayException implements Exception {
  final String message;
  const FlightDelayException(this.message);

  @override
  String toString() => message;
}

// There are no delays for the particular flight
class NoDelayDataException extends FlightDelayException {
  final String flightNumber;
  const NoDelayDataException(this.flightNumber)
      : super('No delay history found for $flightNumber.');
}

// Parses the flightDelayStats. Runs on a background isolate so it doesn't freeze the UI.
FlightDelayStats parseFlightDelayStats(String body) {
  final json = jsonDecode(body) as Map<String, dynamic>;
  return FlightDelayStats.fromJson(json);
}