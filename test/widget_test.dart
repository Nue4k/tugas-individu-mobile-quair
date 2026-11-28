import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quair/models/air_quality.dart';
import 'package:quair/screens/air_quality_screen.dart';
import 'package:quair/services/air_quality_service.dart';
import 'package:quair/services/city_storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeAirQualityService extends AirQualityService {
  _FakeAirQualityService({required this.onFetch});

  final Future<AirQualityData> Function(String city) onFetch;
  final List<String> requestedCities = <String>[];

  @override
  Future<AirQualityData> fetchByCity(String city) {
    requestedCities.add(city);
    return onFetch(city);
  }
}

AirQualityData _sampleData(String city, {int usAqi = 42}) {
  return AirQualityData(
    cityName: city,
    admin1: 'Jawa Barat',
    country: 'Indonesia',
    latitude: -6.9175,
    longitude: 107.6191,
    usAqi: usAqi,
    europeanAqi: 30,
    pm25: 12.4,
    pm10: 21.0,
    ozone: 38.5,
    nitrogenDioxide: 14.2,
    sulphurDioxide: 3.1,
    carbonMonoxide: 220.0,
    observedAt: '2026-11-28T21:00',
  );
}

void main() {
  testWidgets('displays loading state then success state', (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final completer = Completer<AirQualityData>();
    final fakeService = _FakeAirQualityService(
      onFetch: (_) => completer.future,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: AirQualityScreen(
          apiService: fakeService,
          storageService: CityStorageService(),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    completer.complete(_sampleData('Jakarta', usAqi: 42));
    await tester.pumpAndSettle();

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Jakarta'), findsWidgets);
    expect(find.text('42'), findsOneWidget);
    expect(find.text('Baik'), findsOneWidget);
    expect(find.text('PM2.5'), findsOneWidget);
  });

  testWidgets('displays error state and retries on Coba Lagi', (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    var attempts = 0;
    final fakeService = _FakeAirQualityService(
      onFetch: (city) async {
        attempts++;
        if (attempts == 1) {
          throw const AirQualityException('Kota tidak ditemukan.');
        }
        return _sampleData(city, usAqi: 85);
      },
    );

    await tester.pumpWidget(
      MaterialApp(
        home: AirQualityScreen(
          apiService: fakeService,
          storageService: CityStorageService(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Kota tidak ditemukan.'), findsOneWidget);
    expect(find.text('Coba Lagi'), findsOneWidget);

    await tester.tap(find.text('Coba Lagi'));
    await tester.pumpAndSettle();

    expect(attempts, 2);
    expect(find.text('85'), findsOneWidget);
    expect(find.text('Sedang'), findsOneWidget);
  });

  testWidgets('loads last searched city and persists new searches', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      CityStorageService.lastCityKey: 'Bandung',
      CityStorageService.historyKey: <String>['Bandung'],
    });
    final fakeService = _FakeAirQualityService(
      onFetch: (city) async => _sampleData(city, usAqi: 60),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: AirQualityScreen(
          apiService: fakeService,
          storageService: CityStorageService(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(fakeService.requestedCities, <String>['Bandung']);

    await tester.enterText(find.byType(TextField), 'Surabaya');
    await tester.tap(find.text('Cari'));
    await tester.pumpAndSettle();

    expect(fakeService.requestedCities, <String>['Bandung', 'Surabaya']);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(CityStorageService.lastCityKey), 'Surabaya');
  });
}
