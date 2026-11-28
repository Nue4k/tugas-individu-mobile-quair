import 'package:material_ui/material_ui.dart';

import '../models/air_quality.dart';
import '../services/air_quality_service.dart';
import '../services/city_storage_service.dart';

class AirQualityScreen extends StatefulWidget {
  const AirQualityScreen({
    super.key,
    this.apiService,
    this.storageService,
  });

  final AirQualityService? apiService;
  final CityStorageService? storageService;

  @override
  State<AirQualityScreen> createState() => _AirQualityScreenState();
}

class _AirQualityScreenState extends State<AirQualityScreen> {
  late final AirQualityService _apiService;
  late final CityStorageService _storageService;
  final TextEditingController _searchController = TextEditingController();

  late Future<AirQualityData> _airQualityFuture;
  String _currentCity = CityStorageService.defaultCity;
  List<String> _history = <String>[];

  @override
  void initState() {
    super.initState();
    _apiService = widget.apiService ?? AirQualityService();
    _storageService = widget.storageService ?? CityStorageService();
    _airQualityFuture = _loadInitialCity();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<AirQualityData> _loadInitialCity() async {
    final lastCity = await _storageService.getLastCity();
    final history = await _storageService.getSearchHistory();
    if (mounted) {
      setState(() {
        _currentCity = lastCity;
        _searchController.text = lastCity;
        _history = history;
      });
    }
    return _apiService.fetchByCity(lastCity);
  }

  Future<void> _searchCity(String rawCity) async {
    final city = rawCity.trim();
    if (city.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masukkan nama kota terlebih dahulu.')),
      );
      return;
    }

    FocusScope.of(context).unfocus();
    _searchController.text = city;

    setState(() {
      _currentCity = city;
      _airQualityFuture = _apiService.fetchByCity(city);
    });

    final updatedHistory = await _storageService.saveCity(city);
    if (mounted) {
      setState(() {
        _history = updatedHistory;
      });
    }
  }

  void _refreshCurrentCity() {
    setState(() {
      _airQualityFuture = _apiService.fetchByCity(_currentCity);
    });
  }

  Future<void> _clearHistory() async {
    await _storageService.clearHistory();
    if (mounted) {
      setState(() {
        _history = <String>[];
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: colorScheme.primaryContainer,
        foregroundColor: colorScheme.onPrimaryContainer,
        title: const Row(
          children: [
            Icon(Icons.air_rounded),
            SizedBox(width: 10),
            Text(
              'QuAir',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: _refreshCurrentCity,
            tooltip: 'Muat ulang',
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildSearchBar(colorScheme),
            if (_history.isNotEmpty) ...[
              const SizedBox(height: 12),
              _buildHistorySection(colorScheme),
            ],
            const SizedBox(height: 16),
            FutureBuilder<AirQualityData>(
              future: _airQualityFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return _buildLoadingState(colorScheme);
                }
                if (snapshot.hasError) {
                  return _buildErrorState(snapshot.error, colorScheme);
                }
                if (!snapshot.hasData) {
                  return _buildErrorState(
                    const AirQualityException('Data kualitas udara tidak tersedia.'),
                    colorScheme,
                  );
                }
                return _buildSuccessState(snapshot.data!, colorScheme);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchBar(ColorScheme colorScheme) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _searchController,
            textInputAction: TextInputAction.search,
            onSubmitted: _searchCity,
            decoration: InputDecoration(
              hintText: 'Cari kota (mis. Jakarta, Bandung)...',
              prefixIcon: const Icon(Icons.location_city_rounded),
              suffixIcon: IconButton(
                onPressed: () => _searchController.clear(),
                tooltip: 'Bersihkan',
                icon: const Icon(Icons.clear_rounded),
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              filled: true,
              fillColor: colorScheme.surfaceContainerLow,
            ),
          ),
        ),
        const SizedBox(width: 10),
        FilledButton.icon(
          onPressed: () => _searchCity(_searchController.text),
          icon: const Icon(Icons.search_rounded),
          label: const Text('Cari'),
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHistorySection(ColorScheme colorScheme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Riwayat Pencarian',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
            ),
            TextButton(
              onPressed: _clearHistory,
              child: const Text('Hapus'),
            ),
          ],
        ),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: _history.map((city) {
            final isSelected = city.toLowerCase() == _currentCity.toLowerCase();
            return ActionChip(
              avatar: Icon(
                isSelected ? Icons.location_on : Icons.history_rounded,
                size: 16,
              ),
              label: Text(city),
              onPressed: () => _searchCity(city),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildLoadingState(ColorScheme colorScheme) {
    return Card(
      elevation: 0,
      color: colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
        child: Column(
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(
              'Mengambil data kualitas udara untuk $_currentCity...',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(Object? error, ColorScheme colorScheme) {
    final message = error is AirQualityException
        ? error.message
        : 'Gagal memuat data kualitas udara.';

    return Card(
      elevation: 0,
      color: colorScheme.errorContainer.withValues(alpha: 0.45),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(
              Icons.cloud_off_rounded,
              size: 48,
              color: colorScheme.error,
            ),
            const SizedBox(height: 12),
            Text(
              'Terjadi Kesalahan',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colorScheme.error,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _refreshCurrentCity,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSuccessState(AirQualityData data, ColorScheme colorScheme) {
    final category = data.category;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          elevation: 0,
          color: category.color.withValues(alpha: 0.14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: category.color.withValues(alpha: 0.4)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.location_on_rounded, color: category.color),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        data.cityName,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: category.color,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        category.label,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                if (data.locationSubtitle.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    data.locationSubtitle,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                  ),
                ],
                const SizedBox(height: 20),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${data.usAqi}',
                      style: Theme.of(context).textTheme.displayLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: category.color,
                            height: 1,
                          ),
                    ),
                    const SizedBox(width: 10),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text(
                        'US AQI',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: colorScheme.onSurfaceVariant,
                            ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  category.advice,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 12),
                Text(
                  'Terakhir diperbarui: ${data.observedAt}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Detail Polutan Udara',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.9,
          children: [
            _PollutantCard(
              name: 'PM2.5',
              value: data.pm25,
              colorScheme: colorScheme,
            ),
            _PollutantCard(
              name: 'PM10',
              value: data.pm10,
              colorScheme: colorScheme,
            ),
            _PollutantCard(
              name: 'O₃ (Ozon)',
              value: data.ozone,
              colorScheme: colorScheme,
            ),
            _PollutantCard(
              name: 'NO₂',
              value: data.nitrogenDioxide,
              colorScheme: colorScheme,
            ),
            _PollutantCard(
              name: 'SO₂',
              value: data.sulphurDioxide,
              colorScheme: colorScheme,
            ),
            _PollutantCard(
              name: 'CO',
              value: data.carbonMonoxide,
              colorScheme: colorScheme,
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          'Sumber: Open-Meteo Air Quality API (US AQI)',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
        ),
      ],
    );
  }
}

class _PollutantCard extends StatelessWidget {
  const _PollutantCard({
    required this.name,
    required this.value,
    required this.colorScheme,
  });

  final String name;
  final double? value;
  final ColorScheme colorScheme;

  @override
  Widget build(BuildContext context) {
    final formatted = value == null ? '-' : '${value!.toStringAsFixed(1)} µg/m³';

    return Card(
      elevation: 0,
      color: colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              name,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              formatted,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
