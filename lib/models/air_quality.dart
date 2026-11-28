import 'package:material_ui/material_ui.dart';

class AqiCategory {
  const AqiCategory({
    required this.label,
    required this.advice,
    required this.color,
  });

  final String label;
  final String advice;
  final Color color;

  static AqiCategory fromUsAqi(int aqi) {
    if (aqi <= 50) {
      return const AqiCategory(
        label: 'Baik',
        advice: 'Kualitas udara sangat baik dan aman untuk aktivitas luar ruangan.',
        color: Color(0xFF16A34A),
      );
    }
    if (aqi <= 100) {
      return const AqiCategory(
        label: 'Sedang',
        advice: 'Kualitas udara dapat diterima. Kelompok sensitif sebaiknya mengurangi aktivitas berat.',
        color: Color(0xFFD97706),
      );
    }
    if (aqi <= 150) {
      return const AqiCategory(
        label: 'Tidak Sehat (Kelompok Sensitif)',
        advice: 'Anak-anak, lansia, dan penderita gangguan pernapasan sebaiknya membatasi aktivitas di luar.',
        color: Color(0xFFEA580C),
      );
    }
    if (aqi <= 200) {
      return const AqiCategory(
        label: 'Tidak Sehat',
        advice: 'Setiap orang dapat mulai merasakan dampak kesehatan. Kurangi aktivitas luar ruangan.',
        color: Color(0xFFDC2626),
      );
    }
    if (aqi <= 300) {
      return const AqiCategory(
        label: 'Sangat Tidak Sehat',
        advice: 'Peringatan kesehatan: hindari aktivitas di luar ruangan dan gunakan masker bila perlu.',
        color: Color(0xFF7C3AED),
      );
    }
    return const AqiCategory(
      label: 'Berbahaya',
      advice: 'Kondisi darurat kesehatan. Tetap di dalam ruangan dengan sirkulasi udara bersih.',
      color: Color(0xFF881337),
    );
  }
}

class AirQualityData {
  const AirQualityData({
    required this.cityName,
    this.admin1,
    required this.country,
    required this.latitude,
    required this.longitude,
    required this.usAqi,
    this.europeanAqi,
    this.pm25,
    this.pm10,
    this.ozone,
    this.nitrogenDioxide,
    this.sulphurDioxide,
    this.carbonMonoxide,
    required this.observedAt,
  });

  final String cityName;
  final String? admin1;
  final String country;
  final double latitude;
  final double longitude;
  final int usAqi;
  final int? europeanAqi;
  final double? pm25;
  final double? pm10;
  final double? ozone;
  final double? nitrogenDioxide;
  final double? sulphurDioxide;
  final double? carbonMonoxide;
  final String observedAt;

  AqiCategory get category => AqiCategory.fromUsAqi(usAqi);

  String get locationSubtitle {
    final parts = <String>[
      if (admin1 != null && admin1!.trim().isNotEmpty && admin1 != cityName)
        admin1!,
      if (country.trim().isNotEmpty) country,
    ];
    return parts.join(', ');
  }
}
