// So the user can search. Very similar to MP3 "position".
class FlightQuery {
  // Flight number with no spaces, i.e. "UA4474".
  final String flightNumber;

  // 3-letter airport codes, e.g. "EWR" and "PIT" - the ? means they can be null, because the route is optional.
  // This is mostly for the situation when one flight number has multiple routes as discussed in the ReadMe.
  final String? from;
  final String? to;

  const FlightQuery({required this.flightNumber, this.from, this.to});

  // build a FlightQuery from a saved Json.
  factory FlightQuery.fromJson(Map<String, dynamic> json) => FlightQuery(
        flightNumber: json['flightNumber'] as String,
        from: json['from'] as String?,
        to: json['to'] as String?,
      );

  // Turn a FlightQuery into a JSON for saving.
  Map<String, dynamic> toJson() => {
        'flightNumber': flightNumber,
        if (from != null) 'from': from,
        if (to != null) 'to': to,
      };

  // makes sure you can't save a flight twice. 
  @override
  bool operator ==(Object other) =>
      other is FlightQuery &&
      other.flightNumber == flightNumber &&
      other.from == from &&
      other.to == to;
      
  @override
  int get hashCode => Object.hash(flightNumber, from, to);
}