//  Models for the AeroDataBox data
library;
//converts all possible values into whole minutes (e.g. turns 00:08:00 into 8, or if there is
//a day prefix it just converts it into minutes)
int parseDelayMinutes(String value) {
  final negative = value.startsWith('-');
  final parts = value.replaceFirst('-', '').split(':');

  final hourPart = parts[0];
  int hours;
  if (hourPart.contains('.')) {
    final dayAndHour = hourPart.split('.');
    hours = int.parse(dayAndHour[0]) * 24 + int.parse(dayAndHour[1]);
  } else {
    hours = int.parse(hourPart);
  }
  final minutes = parts.length > 1 ? int.parse(parts[1]) : 0;

  final total = hours * 60 + minutes;
  return negative ? -total : total;
}

//parses times as UTC
DateTime? _parseUtc(String? value) {
  if (value == null || value.isEmpty) return null;
  return DateTime.tryParse('${value.replaceFirst(' ', 'T')}Z');
}

//one point in the delay distribution
class DelayPercentile {
  final int percentile;
  final int delayMinutes;

  const DelayPercentile({required this.percentile, required this.delayMinutes});

  // read each key and cast it
  factory DelayPercentile.fromJson(Map<String, dynamic> json) {
    return DelayPercentile(
      percentile: (json['percentile'] as num).toInt(),
      delayMinutes: parseDelayMinutes(json['delay'] as String),
    );
  }
}

/// a range of delay
class DelayBracket {
  final int? fromMinutes;
  final int? toMinutes;

  // number of flights int he range
  final int count;

  // fraction of flights in the range
  final double fraction;

  const DelayBracket({
    required this.fromMinutes,
    required this.toMinutes,
    required this.count,
    required this.fraction,
  });

  factory DelayBracket.fromJson(Map<String, dynamic> json) {
    final from = json['delayedFrom'] as String?;
    final to = json['delayedTo'] as String?;
    return DelayBracket(
      fromMinutes: from == null ? null : parseDelayMinutes(from),
      toMinutes: to == null ? null : parseDelayMinutes(to),
      count: (json['num'] as num).toInt(),
      fraction: (json['percentage'] as num).toDouble(),
    );
  }
}

// delay stats for one specific airport
class DelayStats {
  //ICAO airport code, i.e. KPIT for Pittsburgh Intl.
  final String airportIcao;

  final String statsClass;
  final int? scheduledHourUtc;

  final int medianDelayMinutes;
  final List<DelayPercentile> percentiles;
  final int flightsConsidered;
  final List<DelayBracket> brackets;

  //time window the stats were collected over
  final DateTime? fromUtc;
  final DateTime? toUtc;

  const DelayStats({
    required this.airportIcao,
    required this.statsClass,
    required this.scheduledHourUtc,
    required this.medianDelayMinutes,
    required this.percentiles,
    required this.flightsConsidered,
    required this.brackets,
    required this.fromUtc,
    required this.toUtc,
  });

  // Builds the lists inside it using each child class's fromJson.
  // ?? gives a backup value if the API skips a field.
  factory DelayStats.fromJson(Map<String, dynamic> json) {
    final percentiles = (json['delayPercentiles'] as List<dynamic>? ?? const [])
        .map((e) => DelayPercentile.fromJson(e as Map<String, dynamic>));
    final brackets =
        (json['numFlightsDelayedBrackets'] as List<dynamic>? ?? const [])
            .map((e) => DelayBracket.fromJson(e as Map<String, dynamic>));

    return DelayStats(
      airportIcao: json['airportIcao'] as String? ?? '',
      statsClass: json['class'] as String? ?? '',
      scheduledHourUtc: (json['scheduledHourUtc'] as num?)?.toInt(),
      medianDelayMinutes:
          parseDelayMinutes(json['medianDelay'] as String? ?? '00:00:00'),
      percentiles: List.unmodifiable(percentiles),
      flightsConsidered: (json['numConsideredFlights'] as num?)?.toInt() ?? 0,
      brackets: List.unmodifiable(brackets),
      fromUtc: _parseUtc(json['fromUtc'] as String?),
      toUtc: _parseUtc(json['toUtc'] as String?),
    );
  }
}

// The full response for one flight number.
class FlightDelayStats {
  final String flightNumber;
  final List<DelayStats> origins;
  final List<DelayStats> destinations;

  const FlightDelayStats({
    required this.flightNumber,
    required this.origins,
    required this.destinations,
  });

  bool get isEmpty => origins.isEmpty && destinations.isEmpty;

  factory FlightDelayStats.fromJson(Map<String, dynamic> json) {
    List<DelayStats> readList(String key) => List.unmodifiable(
          (json[key] as List<dynamic>? ?? const [])
              .map((e) => DelayStats.fromJson(e as Map<String, dynamic>)),
        );

    return FlightDelayStats(
      flightNumber: json['number'] as String? ?? '',
      origins: readList('origins'),
      destinations: readList('destinations'),
    );
  }
}