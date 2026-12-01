import 'package:flutter/foundation.dart';
import '../models/flight_query.dart';
import '../services/flight_delay_source.dart';
import 'flight_delay_builder.dart';
import 'flight_delay_rows.dart';

//VM for being able to search flights. 
class FlightSearchVM extends ChangeNotifier {
  FlightSearchVM(this._source, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final FlightDelaySource _source;
 
  final DateTime Function() _clock;

 // states

  var _busy = false;
  FlightDelayDetails? _result;
  String? _error;
  String? _emptyMessage;
  String? _inputError;

  // loading state
  bool get busy => _busy;

  // loaded state
  FlightDelayDetails? get result => _result;

  // error state
  String? get error => _error;

  // empty data
  String? get emptyMessage => _emptyMessage;

  // bad input
  String? get inputError => _inputError;

  FlightQuery? _lastQuery;

  // increases with each search
  int _requestId = 0;
  bool _disposed = false;

  // make sure what the user type is correct.
  static final _flightPattern =
      RegExp(r'^([A-Z0-9]{2}|[A-Z]{3})\d{1,4}[A-Z]?$');
  static final _airportPattern = RegExp(r'^[A-Z]{3,4}$');

  /// search for a flight number, potentially on a certain route
  Future<void> search(String flightNumber,
      {String from = '', String to = ''}) async {
    final number = flightNumber.replaceAll(RegExp(r'\s+'), '').toUpperCase();
    final fromCode = from.trim().toUpperCase();
    final toCode = to.trim().toUpperCase();

    final problem = _validate(number, fromCode, toCode);
    if (problem != null) {
      _inputError = problem;
      _notify();
      return;
    }

    await _run(FlightQuery(
      flightNumber: number,
      from: fromCode.isEmpty ? null : fromCode,
      to: toCode.isEmpty ? null : toCode,
    ));
  }

  // Run a search for a pre-saved flight
  Future<void> searchQuery(FlightQuery query) => _run(query);

  // Repeat the last search (try again)
  Future<void> retry() async {
    final q = _lastQuery;
    if (q != null) await _run(q);
  }
 // starting state/cancel search
  void clear() {
    _requestId++;
    _busy = false;
    _result = null;
    _error = null;
    _emptyMessage = null;
    _inputError = null;
    _notify();
  }

  Future<void> _run(FlightQuery query) async {
    _lastQuery = query;
    final id = ++_requestId;

    // set the flag and notify
    _busy = true;
    _result = null;
    _error = null;
    _emptyMessage = null;
    _inputError = null;
    _notify();

    try {
      final stats = await _source.fetchDelays(query.flightNumber);
      if (id != _requestId) return; //new search has started

      final details = buildFlightDelayDetails(stats, query, now: _clock());
      if (details == null) {
        _emptyMessage = noRouteMessage(stats, query);
      } else {
        _result = details;
      }
    } on NoDelayDataException catch (e) {
      if (id != _requestId) return;
      _emptyMessage = e.message;
    } on FlightDelayException catch (e) {
      if (id != _requestId) return;
      _error = e.message;
    } catch (_) {
      if (id != _requestId) return;
      _error = 'Something went wrong. Please try again.';
    } finally {
      if (id == _requestId) {
        _busy = false;
        _notify();
      }
    }
  }
  
  String? _validate(String number, String from, String to) {
    if (number.isEmpty) return 'Enter a flight number, like UA1234.';
    if (!_flightPattern.hasMatch(number)) {
      //possible errors
      return "That doesn't look like a flight number. Try something like UA1234.";
    }
    if (from.isNotEmpty && !_airportPattern.hasMatch(from)) {
      return 'Use a 3-letter airport code for From, like EWR.';
    }
    if (to.isNotEmpty && !_airportPattern.hasMatch(to)) {
      return 'Use a 3-letter airport code for To, like PIT.';
    }
    if (from.isNotEmpty && from == to) {
      return "From and To can't be the same airport.";
    }
    return null;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}