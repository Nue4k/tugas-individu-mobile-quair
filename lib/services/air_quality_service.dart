import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/air_quality.dart';

class AirQualityException implements Exception {
  const AirQualityException(this.message);

  final String message;

  @override
  String toString() => message;
}

class AirQualityService {
  AirQualityService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static const Duration _timeout = Duration(seconds: 15);

  Future<AirQualityData> fetchByCity(String city) async {
    final trimmedCity = city.trim();
    if (trimmedCity.isEmpty) {
      throw const AirQualityException('Nama kota tidak boleh kosong.');
    }

    try {
      final geoUri = Uri.https(
        'geocoding-api.open-meteo.com',
        '/v1/search',
        <String, String>{
          'name': trimmedCity,
          'count': '1',
          'language': 'id',
          'format': 'json',
        },
      );

      final geoResponse = await _client.get(geoUri).timeout(_timeout);
      if (geoResponse.statusCode != 200) {
        throw AirQualityException(
          'Gagal mencari lokasi (kode ${geoResponse.statusCode}).',
        );
      }

      final geoJson = jsonDecode(geoResponse.body) as Map<String, dynamic>;
      final results = geoJson['results'] as List<dynamic>?;
      if (results == null || results.isEmpty) {
        throw AirQualityException(
          'Kota "$trimmedCity" tidak ditemukan. Periksa ejaan nama kota.',
        );
      }

      final location = results.first as Map<String, dynamic>;
      final lat = (location['latitude'] as num).toDouble();
      final lon = (location['longitude'] as num).toDouble();
      final cityName = (location['name'] as String?) ?? trimmedCity;
      final admin1 = location['admin1'] as String?;
      final country = (location['country'] as String?) ?? '';

      final aqiUri = Uri.https(
        'air-quality-api.open-meteo.com',
        '/v1/air-quality',
        <String, String>{
          'latitude': lat.toString(),
          'longitude': lon.toString(),
          'current':
              'us_aqi,european_aqi,pm10,pm2_5,carbon_monoxide,nitrogen_dioxide,sulphur_dioxide,ozone',
          'timezone': 'auto',
        },
      );

      final aqiResponse = await _client.get(aqiUri).timeout(_timeout);
      if (aqiResponse.statusCode != 200) {
        throw AirQualityException(
          'Gagal mengambil data kualitas udara (kode ${aqiResponse.statusCode}).',
        );
      }

      final aqiJson = jsonDecode(aqiResponse.body) as Map<String, dynamic>;
      final current = aqiJson['current'] as Map<String, dynamic>?;
      if (current == null) {
        throw const AirQualityException(
          'Data kualitas udara tidak tersedia untuk lokasi ini.',
        );
      }

      final usAqi = (current['us_aqi'] as num?)?.round();
      final europeanAqi = (current['european_aqi'] as num?)?.round();
      final primaryAqi = usAqi ?? europeanAqi;
      if (primaryAqi == null) {
        throw const AirQualityException(
          'Data kualitas udara tidak tersedia untuk lokasi ini.',
        );
      }

      return AirQualityData(
        cityName: cityName,
        admin1: admin1,
        country: country,
        latitude: lat,
        longitude: lon,
        usAqi: primaryAqi,
        europeanAqi: europeanAqi,
        pm25: (current['pm2_5'] as num?)?.toDouble(),
        pm10: (current['pm10'] as num?)?.toDouble(),
        ozone: (current['ozone'] as num?)?.toDouble(),
        nitrogenDioxide: (current['nitrogen_dioxide'] as num?)?.toDouble(),
        sulphurDioxide: (current['sulphur_dioxide'] as num?)?.toDouble(),
        carbonMonoxide: (current['carbon_monoxide'] as num?)?.toDouble(),
        observedAt: (current['time'] as String?) ?? '-',
      );
    } on AirQualityException {
      rethrow;
    } on TimeoutException {
      throw const AirQualityException(
        'Koneksi habis waktu. Periksa jaringan internet Anda lalu coba lagi.',
      );
    } on SocketException {
      throw const AirQualityException(
        'Tidak ada koneksi internet. Periksa jaringan Anda lalu coba lagi.',
      );
    } on http.ClientException {
      throw const AirQualityException(
        'Terjadi gangguan koneksi ke server. Silakan coba lagi.',
      );
    } catch (_) {
      throw const AirQualityException(
        'Terjadi kesalahan saat memproses data kualitas udara.',
      );
    }
  }
}
