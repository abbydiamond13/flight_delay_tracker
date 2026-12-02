import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:flight_delay_tracker/models/flight_delay_stats.dart';
import 'package:flight_delay_tracker/services/flight_delay_source.dart';
import 'package:flight_delay_tracker/viewmodels/flight_search_vm.dart';

// Fake API to not use up the credits
class FakeSource implements FlightDelaySource {
  FakeSource(this.handler);

  final Future<FlightDelayStats> Function(String flightNumber) handler;
  var calls = 0;

  @override
  Future<FlightDelayStats> fetchDelays(String flightNumber) {
    calls++;
    return handler(flightNumber);
  }
}

void main() {
  // Data read from the mock file (UA4474) taken from the website
  late FlightDelayStats ua4474;
  setUpAll(() {
    var json = File('assets/mock/mock_delays.json').readAsStringSync();
    ua4474 = parseFlightDelayStats(json);
  });

  group('Testing FlightSearchVM (ViewModel)', () {
    test('EWR to PIT should show the correct delays', () async {
      var vm = FlightSearchVM(FakeSource((_) async => ua4474));

      await vm.search('UA4474', from: 'EWR', to: 'PIT');

      expect(vm.result!.departure!.medianLabel, '12 min late');
      expect(vm.result!.departure!.onTimeLabel, '58% on time');
      expect(vm.result!.arrival!.medianLabel, '5 min early');
      expect(vm.result!.arrival!.onTimeLabel, '72% on time');
    });

    test('A route the flight never flew should show the empty state',
        () async {
      var vm = FlightSearchVM(FakeSource((_) async => ua4474));

      await vm.search('UA4474', from: 'LAX', to: 'SFO');

      expect(vm.result, null);
      expect(vm.emptyMessage != null, true);
    });

    test('A failed request should show an error', () async {
      var vm = FlightSearchVM(FakeSource(
          (_) async => throw const FlightDelayException('No internet.')));

      await vm.search('UA4474');

      expect(vm.error, 'No internet.');
      expect(vm.result, null);
    });

    test('A bad flight number should not call the API', () async {
      var source = FakeSource((_) async => ua4474);
      var vm = FlightSearchVM(source);

      await vm.search('hello');

      expect(vm.inputError != null, true);
      expect(source.calls, 0);
    });
  });
}