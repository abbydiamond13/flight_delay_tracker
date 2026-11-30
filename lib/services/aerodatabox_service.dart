import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/flight_delay_stats.dart';
import 'flight_delay_source.dart';

//Based on the LaunchLibraryApi from the in-class example
//use the actual API to get the actual data

class AeroDataBoxService implements FlightDelaySource {
  final http.Client _client;

  // API key
  final String _apiKey;

  // APIs address
  static const _host = 'aerodatabox.p.rapidapi.com';
  static const _base = 'https://$_host';

  // give up if server doesn't answer within 15 seconds.
  static const _timeout = Duration(seconds: 15);

  AeroDataBoxService(this._client, this._apiKey);

  /// Delay statistics for a flight number
  @override
  Future<FlightDelayStats> fetchDelays(String flightNumber) async {
    final cleaned = flightNumber.replaceAll(' ', '').toUpperCase();
    final uri = Uri.parse('$_base/flights/$cleaned/delays');

    final http.Response r;
    try {
      r = await _client.get(uri, headers: {
        'X-RapidAPI-Key': _apiKey,
        'X-RapidAPI-Host': _host,
      }).timeout(_timeout);
    } on TimeoutException {
      throw const FlightDelayException(
          'The request timed out. Check your connection and try again.');
    } on SocketException {
      throw const FlightDelayException(
          'No internet connection. Check your connection and try again.');
    } on http.ClientException {
      throw const FlightDelayException(
          'Could not reach the server. Try again in a moment.');
    }

    // edge cases
    switch (r.statusCode) {
      case 200:
        final FlightDelayStats stats;
        try {
          stats = await compute(parseFlightDelayStats, r.body);
        } catch (_) {
          throw const FlightDelayException(
              'Received data in an unexpected format.');
        }
        if (stats.isEmpty) throw NoDelayDataException(cleaned);
        return stats;
      case 204:
      case 404:
        throw NoDelayDataException(cleaned);
      case 401:
      case 403:
        throw const FlightDelayException(
            'There is a problem with the API key or subscription.');
      case 429:
        throw const FlightDelayException(
            'Too many requests. Wait a minute and try again.');
      default:
        throw FlightDelayException(
            'Server error (${r.statusCode}). Try again later.');
    }
  }
}