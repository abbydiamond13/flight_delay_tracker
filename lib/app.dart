import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'config.dart';
import 'services/aerodatabox_service.dart';
import 'services/flight_delay_source.dart';
import 'services/mock_flight_delay_service.dart';
import 'ui/home_screen.dart';
import 'viewmodels/flight_search_vm.dart';
import 'viewmodels/saved_flights_vm.dart';

// Sets up all the services and VMs
class FlightDelayApp extends StatelessWidget {
  const FlightDelayApp({super.key});

  @override
  Widget build(BuildContext context) {
    // All dependencies in one place
    return MultiProvider(
      providers: [
        Provider<http.Client>(
          create: (_) => http.Client(),
          dispose: (_, client) => client.close(),
        ),

        // Data source (also decides real or fake)
        ProxyProvider<http.Client, FlightDelaySource>(
          update: (_, client, __) => useMockData
              ? MockFlightDelayService(rootBundle)
              : AeroDataBoxService(client, aeroDataBoxKey),
        ),

        // Search VM
        ChangeNotifierProvider<FlightSearchVM>(
          create: (ctx) => FlightSearchVM(ctx.read<FlightDelaySource>()),
        ),

        // My flights VM
        ChangeNotifierProvider<SavedFlightsVM>(
          create: (_) => SavedFlightsVM(),
        ),
      ],
      child: MaterialApp(
        title: 'Flight Delay Tracker',
        debugShowCheckedModeBanner: false,
        
        theme: ThemeData(colorSchemeSeed: Colors.blue),

        home: const HomeScreen(),
      ),
    );
  }
}