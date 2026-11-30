import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import '../models/flight_delay_stats.dart';
import 'flight_delay_source.dart';

//Uses mock data instead of calling the API so we don't have to pay.
//Read a JSON file, and implement the same interface as the real service.
//Put any other flight number -> the saved UA 4474 data
//Based on JsonMessageService from MP2
class MockFlightDelayService implements FlightDelaySource {
  final AssetBundle _bundle;
  static const _path = 'assets/mock/mock_delays.json';

  // fake network delay so the loading state is visible.
  static const _latency = Duration(milliseconds: 800);

  MockFlightDelayService(this._bundle);

  /// Returns the saved sample data (or a demo error/empty state).
  @override
  Future<FlightDelayStats> fetchDelays(String flightNumber) async {
    await Future<void>.delayed(_latency);

    final upper = flightNumber.toUpperCase();
    if (upper.startsWith('ERR')) {
      throw const FlightDelayException(
          'Simulated network error. Check your connection and try again.');
    }
    if (upper.startsWith('NIL')) {
      throw NoDelayDataException(upper);
    }

    final raw = await _bundle.loadString(_path);

    // parse on a background isolate
    return compute(parseFlightDelayStats, raw);
  }
}