import 'package:flutter/foundation.dart';
import '../models/flight_query.dart';

//VM used for the "my flights" (saved) list. Planning to incorporate gestures in this process.
//Drag and drop will be save, and the swipe gesture will be removed. 

class SavedFlightsVM extends ChangeNotifier {

  List<FlightQuery> _flights = [];

  // for an undo button (remembers the last flight that was deleted just in case)
  FlightQuery? _lastRemoved;
  var _lastRemovedIndex = 0;

  // Read only copy
  List<FlightQuery> get flights => List.unmodifiable(_flights);

  bool get isEmpty => _flights.isEmpty;

  // true if the search flight is already saved
  bool isSaved(FlightQuery flight) => _flights.contains(flight);

  // Add a flight to the top of the list. Returns false if it was already
  // saved.
  bool save(FlightQuery flight) {
    if (isSaved(flight)) return false;
    _flights = [flight, ..._flights];
    notifyListeners();
    return true;
  }

  // Remove a flight, remembering it in case of undo.
  void remove(FlightQuery flight) {
    final index = _flights.indexOf(flight);
    if (index == -1) return;
    _lastRemoved = flight;
    _lastRemovedIndex = index;
    _flights = [..._flights]..removeAt(index);
    notifyListeners();
  }

  // Undo
  void undoRemove() {
    final flight = _lastRemoved;
    if (flight == null) return;
    _lastRemoved = null;
    final index = _lastRemovedIndex.clamp(0, _flights.length);
    _flights = [..._flights]..insert(index, flight);
    notifyListeners();
  }
}