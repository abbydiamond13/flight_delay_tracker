import '../models/flight_delay_stats.dart';
import '../models/flight_query.dart';
import 'flight_delay_rows.dart';

// Picks the right route and turns the raw data into ready-to-show text
// (like MP3's PortfolioVM rows getter).
// A flight is considered on time if its 15 or less minutes late
const int onTimeLimitMinutes = 15;

// old data warning
const Duration staleAfter = Duration(days: 60);

// making sure departures and arrivals are paired
const Duration _pairingWindow = Duration(days: 3);

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

//Add the K to the beginning of airport codes so the API can understand it,
//and vice versa
String airportToIcao(String code) {
  final c = code.trim().toUpperCase();
  return c.length == 3 ? 'K$c' : c;
}
String toDisplayCode(String icao) =>
    icao.length == 4 && icao.startsWith('K') ? icao.substring(1) : icao;

// Pick the right route

// From a list of entries, pick the newest/best one.
DelayStats? pickBestStats(List<DelayStats> entries, {String? airportIcao}) {
  //keep entires that match our airport code
  final matches = airportIcao == null
      ? entries
      : entries.where((e) => e.airportIcao == airportIcao).toList();
  if (matches.isEmpty) return null;

  // newest first
  final epoch = DateTime.utc(1970);
  final sorted = [...matches]..sort((a, b) {
      final byDate = (b.toUtc ?? epoch).compareTo(a.toUtc ?? epoch);
      return byDate != 0
          ? byDate
          : b.flightsConsidered.compareTo(a.flightsConsidered);
    });
  return sorted.first;
}

// From the list of entries, return the one whose data ends closest to the desired date
DelayStats? _closestTo(List<DelayStats> entries, DateTime? target) {
  if (target == null) return null;
  DelayStats? best;
  Duration? bestGap;
  for (final e in entries) {
    final t = e.toUtc;
    if (t == null) continue;
    final gap = t.difference(target).abs(); // how far apart the end dates are
    if (gap <= _pairingWindow && (bestGap == null || gap < bestGap)) {
      best = e;
      bestGap = gap;
    }
  }
  return best;
}

// Choose which departure and which arrival entry to show.
// i.e. UA 4474 has departure data from 7 airports, so we have to pick.
({DelayStats? departure, DelayStats? arrival}) selectRouteStats(
  FlightDelayStats stats,
  FlightQuery query,
) {
  final fromIcao = query.from == null ? null : airportToIcao(query.from!);
  final toIcao = query.to == null ? null : airportToIcao(query.to!);

  DelayStats? dep;
  DelayStats? arr;

  if (fromIcao == null && toIcao == null) {
    // If no airports typed: show the newest arrival, plus the departure from the same trip.
    arr = pickBestStats(stats.destinations);
    dep = arr == null
        ? pickBestStats(stats.origins)
        : _closestTo(stats.origins, arr.toUtc);
  } else {
    // Airports typed: find the newest entry for each one.
    if (fromIcao != null) {
      dep = pickBestStats(stats.origins, airportIcao: fromIcao);
    }
    if (toIcao != null) {
      arr = pickBestStats(stats.destinations, airportIcao: toIcao);
    }
    // Only one airport typed: find the other end of the same trip.
    if (fromIcao == null && arr != null) {
      dep = _closestTo(stats.origins, arr.toUtc);
    }
    if (toIcao == null && dep != null) {
      arr = _closestTo(stats.destinations, dep.toUtc);
    }
  }

  return (departure: dep, arrival: arr);
}

// MATH 

// share of flights that were on time
double onTimeFraction(DelayStats s) {
  if (s.flightsConsidered == 0) return 0; // avoid dividing by zero
  final onTime = s.brackets
      .where((b) => b.toMinutes != null && b.toMinutes! <= onTimeLimitMinutes)
      .fold<int>(0, (sum, b) => sum + b.count);
  return (onTime / s.flightsConsidered).clamp(0.0, 1.0);
}

// Formatting

// turn minutes into readable text
String formatMinutes(int minutes) {
  if (minutes < 60) return '$minutes min';
  final h = minutes ~/ 60; // whole hours
  final m = minutes % 60; // leftover minutes
  return m == 0 ? '$h hr' : '$h hr $m min';
}

// turn a delay into readable text (negative minutes = early)
String formatMedian(int minutes) {
  if (minutes == 0) return 'On schedule';
  return minutes < 0
      ? '${formatMinutes(-minutes)} early'
      : '${formatMinutes(minutes)} late';
}

// Sort delays into cateogries for the color
DelaySeverity severityForMinutes(int minutes) {
  if (minutes <= -onTimeLimitMinutes) return DelaySeverity.early; // early
  if (minutes < onTimeLimitMinutes) return DelaySeverity.onTime; // within 15
  if (minutes < 30) return DelaySeverity.minor; // 15-29 late
  if (minutes < 60) return DelaySeverity.moderate; // 30-59 late
  return DelaySeverity.severe; // 1hr+ or more late
}

// Turn a range of minutes into text
String _span(int a, int b) {
  if (a < 60 && b < 60) return '$a–$b min';
  if (a % 60 == 0 && b % 60 == 0) return '${a ~/ 60}–${b ~/ 60} hr';
  return '${formatMinutes(a)}–${formatMinutes(b)}';
}

// Label for one chart bar
String bracketLabel(DelayBracket b) {
  final from = b.fromMinutes;
  final to = b.toMinutes;
  // -15 - 15 = on time
  if (from == -onTimeLimitMinutes && to == onTimeLimitMinutes) {
    return 'On time (±15 min)';
  }
  // No end means "or more"
  if (to == null && from != null) return 'More than ${formatMinutes(from)} late';
  // A late range
  if (from != null && to != null && from >= 0) return '${_span(from, to)} late';
  // An early range
  if (from != null && to != null) return '${_span(-to, -from)} early';
  return 'Other';
}

// Color category for the chart bar
DelaySeverity _bracketSeverity(DelayBracket b) {
  final from = b.fromMinutes;
  final to = b.toMinutes;
  if (to != null && to <= -onTimeLimitMinutes) return DelaySeverity.early;
  if (from == null || from < onTimeLimitMinutes) return DelaySeverity.onTime;
  return severityForMinutes(from);
}

// Turn a decimal into a whole percent
String _percent(double fraction) => '${(fraction * 100).round()}%';

// Dates that the data covers
String formatDateRange(DateTime? from, DateTime? to, DateTime now) {
  if (from == null || to == null) return '';
  final showYear = from.year != to.year || to.year != now.year;
  String fmt(DateTime d) =>
      '${_months[d.month - 1]} ${d.day}${showYear ? ', ${d.year}' : ''}';
  return '${fmt(from)} – ${fmt(to)}';
}

// Display classes

// Chart bars for one airport
// also combine early into one big bar because that doesn't really matter
List<DelayBarRow> buildBars(DelayStats s) {
  final total = s.flightsConsidered;
  double frac(int count) => total == 0 ? 0 : count / total;

  var earlyCount = 0;
  final bars = <DelayBarRow>[];
  for (final b in s.brackets) {
    final to = b.toMinutes;
    if (to != null && to <= -onTimeLimitMinutes) {
      earlyCount += b.count;
      continue;
    }
    bars.add(DelayBarRow(
      rangeLabel: bracketLabel(b),
      count: b.count,
      fraction: frac(b.count),
      percentLabel: _percent(frac(b.count)),
      severity: _bracketSeverity(b),
    ));
  }

  // Put the early bar first and then everything else
  return List.unmodifiable([
    DelayBarRow(
      rangeLabel: '15+ min early',
      count: earlyCount,
      fraction: frac(earlyCount),
      percentLabel: _percent(frac(earlyCount)),
      severity: DelaySeverity.early,
    ),
    ...bars,
  ]);
}

// Build one card for one end of the trip
AirportDelayCard buildAirportCard(
  DelayStats s, {
  required bool isDeparture,
  required DateTime now,
}) {
  final code = toDisplayCode(s.airportIcao);
  final onTime = onTimeFraction(s);
  final pct = (onTime * 100).round();
  final flights =
      s.flightsConsidered == 1 ? '1 flight' : '${s.flightsConsidered} flights';
  final range = formatDateRange(s.fromUtc, s.toUtc, now);
  final median = formatMedian(s.medianDelayMinutes);
  final title = isDeparture ? 'Leaving $code' : 'Arriving $code';
  final stale = s.toUtc != null && now.difference(s.toUtc!) > staleAfter;

  return AirportDelayCard(
    airportCode: code,
    titleLabel: title,
    medianLabel: median,
    medianSeverity: severityForMinutes(s.medianDelayMinutes),
    onTimeFraction: onTime,
    onTimeLabel: '$pct% on time',
    sampleLabel:
        range.isEmpty ? 'Based on $flights' : 'Based on $flights · $range',
    isStale: stale,
    bars: buildBars(s),
    // Final text
    semanticsLabel: '$title. Typically ${median.toLowerCase()}. '
        '$pct percent of $flights ${isDeparture ? 'left' : 'arrived'} '
        'within 15 minutes of schedule.',
  );
}

// headline based on how often a flight is on time
String _headline(double onTime) {
  if (onTime >= 0.8) return 'Reliable'; // 80%+ on time
  if (onTime >= 0.6) return 'Usually on time'; // 60-79%
  return 'Often delayed'; // under 60%
}

String _summary(DelayStats? dep, DelayStats? arr) {
  const lateThreshold = 10; 

  if (dep != null && arr != null) {
    final d = toDisplayCode(dep.airportIcao);
    final a = toDisplayCode(arr.airportIcao);
    final depLate = dep.medianDelayMinutes >= lateThreshold;
    final arrLate = arr.medianDelayMinutes >= lateThreshold;
    final aBit = dep.medianDelayMinutes < 30 ? 'a bit late' : 'late';

    // Leaves late, arrives fine (this is UA 4474 EWR -> PIT).
    if (depLate && !arrLate) {
      return 'Usually leaves $d $aBit but makes up time in the air.';
    }
    // Late at both ends.
    if (depLate && arrLate) {
      return 'Tends to run late at both ends: typically '
          '${formatMedian(dep.medianDelayMinutes).toLowerCase()} leaving $d '
          'and ${formatMedian(arr.medianDelayMinutes).toLowerCase()} arriving in $a.';
    }
    // Leaves fine, arrives late.
    if (!depLate && arrLate) {
      return 'Usually leaves $d on time but tends to arrive late in $a.';
    }
    // Fine at both ends.
    return 'Usually on time leaving $d and arriving in $a.';
  }

  // If only one end has data
  final only = dep ?? arr!;
  final code = toDisplayCode(only.airportIcao);
  final verb = dep != null ? 'leaving' : 'arriving in';
  return 'Typically ${formatMedian(only.medianDelayMinutes).toLowerCase()} '
      '$verb $code.';
}

// quick label for a saved flight
String queryLabel(FlightQuery q) {
  if (q.from == null && q.to == null) return q.flightNumber;
  return '${q.flightNumber} · ${q.from ?? 'Any'} → ${q.to ?? 'Any'}';
}

// Build the detail screen
FlightDelayDetails? buildFlightDelayDetails(
  FlightDelayStats stats,
  FlightQuery query, {
  required DateTime now,
}) {
  // Pick the right departure and arrival entries.
  final picked = selectRouteStats(stats, query);
  final dep = picked.departure;
  final arr = picked.arrival;
  if (dep == null && arr == null) return null;

  // Build a card for each end that has data.
  final depCard =
      dep == null ? null : buildAirportCard(dep, isDeparture: true, now: now);
  final arrCard =
      arr == null ? null : buildAirportCard(arr, isDeparture: false, now: now);

  // Add applocable warnings 
  final notes = <String>[
    if (query.from != null && dep == null)
      'No recent departure data from ${query.from} for this flight.',
    if (query.to != null && arr == null)
      'No recent arrival data at ${query.to} for this flight.',
    if ((depCard?.isStale ?? false) || (arrCard?.isStale ?? false))
      'Some of this data is more than 2 months old, so the schedule may '
          'be outdated.',
  ];

  // Make the headline arrivals, not departures
  final headlineSource = (arrCard ?? depCard)!;

  return FlightDelayDetails(
    query: query,
    flightNumberLabel:
        stats.flightNumber.isEmpty ? query.flightNumber : stats.flightNumber,
    routeLabel:
        '${depCard?.airportCode ?? query.from ?? '?'} → ${arrCard?.airportCode ?? query.to ?? '?'}',
    headlineLabel: _headline(headlineSource.onTimeFraction),
    summaryLabel: _summary(dep, arr),
    departure: depCard,
    arrival: arrCard,
    notes: List.unmodifiable(notes),
  );
}

// Mismatched flight data error
String noRouteMessage(FlightDelayStats stats, FlightQuery query) {
  String codes(List<DelayStats> list) {
    final set = list.map((e) => toDisplayCode(e.airportIcao)).toSet();
    return set.isEmpty ? 'none' : set.join(', ');
  }

  final route = '${query.from ?? 'Any'} → ${query.to ?? 'Any'}';
  final number =
      stats.flightNumber.isEmpty ? query.flightNumber : stats.flightNumber;
  return '$number has no recent data for $route. It has departure data '
      'from ${codes(stats.origins)} and arrival data at '
      '${codes(stats.destinations)}.';
}