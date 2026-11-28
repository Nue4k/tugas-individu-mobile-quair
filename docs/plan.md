# Perencanaan Pengembangan Aplikasi QuAir (Per Run)

## Ringkasan Tugas
Membangun aplikasi Flutter **QuAir** (Aplikasi Pengecek Kualitas Udara) yang memenuhi 3 kriteria utama:
1. **REST API**: Mengambil data indeks kualitas udara (AQI) dan polutan dari public API (Open-Meteo Geocoding + Air Quality API, gratis tanpa API key).
2. **Asynchronous UI**: Menggunakan `FutureBuilder<AirQualityData>` untuk menangani state **Loading**, **Success**, dan **Error** di layar.
3. **Local Storage**: Menyimpan kota terakhir yang dicari dan riwayat pencarian menggunakan `SharedPreferences`.

## Strategi Branching
- **Base branch**: `quair-dev`
- Setiap **Run** dikerjakan pada branch fitur tersendiri yang dicabangkan dari `quair-dev`, diverifikasi (`flutter analyze` / `flutter test`), lalu di-merge kembali ke `quair-dev`.

| Run | Nama Branch | Fokus Utama | Verifikasi |
| :--- | :--- | :--- | :--- |
| **Run 1** | `feat/setup-deps-and-model` | Dependencies (`http`, `shared_preferences`), izin Internet Android, dan model `AirQualityData` + `AqiCategory` | `flutter analyze` |
| **Run 2** | `feat/rest-api-service` | Service REST API (`AirQualityService`) ke Open-Meteo Geocoding & Air Quality API | `flutter analyze` |
| **Run 3** | `feat/local-storage-prefs` | Service Local Storage (`CityStorageService`) menggunakan `SharedPreferences` | `flutter analyze` |
| **Run 4** | `feat/async-ui-futurebuilder` | UI `AirQualityScreen` dengan `FutureBuilder` (Loading/Success/Error), search bar, riwayat, dan `main.dart` | `flutter analyze` |
| **Run 5** | `test/widget-and-verification` | Widget & unit test di `test/widget_test.dart` serta verifikasi menyeluruh | `flutter analyze` & `flutter test` |

---

## Rincian Per Run

### Run 1 — Branch: `feat/setup-deps-and-model`
- Tambahkan dependency `http` dan `shared_preferences` ke `pubspec.yaml`.
- Tambahkan `<uses-permission android:name="android.permission.INTERNET"/>` di `android/app/src/main/AndroidManifest.xml`.
- Buat `lib/models/air_quality.dart` berisi `AqiCategory` (kategori US AQI dalam Bahasa Indonesia, warna indikator, saran kesehatan) dan `AirQualityData`.
- Verifikasi: `flutter analyze`.

### Run 2 — Branch: `feat/rest-api-service` *(Kriteria 1: REST API)*
- Buat `lib/services/air_quality_service.dart` berisi `AirQualityService` dan `AirQualityException`.
- Implementasi `fetchByCity(String city)` untuk geocoding nama kota lalu mengambil data AQI & polutan (`pm2_5`, `pm10`, `ozone`, `nitrogen_dioxide`, `sulphur_dioxide`, `carbon_monoxide`) dengan timeout dan penanganan error yang jelas.
- Verifikasi: `flutter analyze`.

### Run 3 — Branch: `feat/local-storage-prefs` *(Kriteria 3: Local Storage)*
- Buat `lib/services/city_storage_service.dart` berisi `CityStorageService` yang membungkus `SharedPreferences`:
  - `last_searched_city` (default `'Jakarta'`).
  - `search_history` (maksimal 8 kota terbaru, tanpa duplikat).
- Verifikasi: `flutter analyze`.

### Run 4 — Branch: `feat/async-ui-futurebuilder` *(Kriteria 2: Asynchronous UI)*
- Buat `lib/screens/air_quality_screen.dart` dengan:
  - `FutureBuilder<AirQualityData>` untuk state **Loading**, **Success**, dan **Error** (+ tombol **Coba Lagi**).
  - Search bar kota dan chip **Riwayat Pencarian** dari `SharedPreferences`.
  - Kartu hero AQI dengan warna sesuai kategori dan grid 6 detail polutan (`PM2.5`, `PM10`, `O₃`, `NO₂`, `SO₂`, `CO`).
- Perbarui `lib/main.dart` menggunakan tema Material 3 dan `AirQualityScreen`.
- Verifikasi: `flutter analyze`.

### Run 5 — Branch: `test/widget-and-verification`
- Perbarui `test/widget_test.dart` untuk menguji state Loading, Success, Error + Retry, serta muat/simpan kota terakhir di `SharedPreferences`.
- Verifikasi akhir: `flutter analyze` dan `flutter test`.

---

## Alur Git Per Run
```powershell
git checkout quair-dev
git checkout -b <nama-branch>
# ... kerjakan & verifikasi ...
git add .
git commit -m "<pesan-commit>"
git checkout quair-dev
git merge <nama-branch>
```
