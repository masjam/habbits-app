import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../theme/app_theme.dart';
import '../widgets/app_badge.dart';
import '../widgets/app_card.dart';

class QiblaScreen extends StatefulWidget {
  const QiblaScreen({super.key});

  @override
  State<QiblaScreen> createState() => _QiblaScreenState();
}

class _QiblaScreenState extends State<QiblaScreen> {
  static const double _kaabaLat = 21.422487;
  static const double _kaabaLng = 39.826206;

  bool _loading = true;
  String? _error;
  double? _lat;
  double? _lng;
  double? _qiblaBearing;
  double? _distanceKm;

  @override
  void initState() {
    super.initState();
    _detectLocation();
  }

  double _calculateBearing(double lat1, double lon1) {
    final phi1 = lat1 * math.pi / 180.0;
    final phi2 = _kaabaLat * math.pi / 180.0;
    final deltaLambda = (_kaabaLng - lon1) * math.pi / 180.0;

    final y = math.sin(deltaLambda) * math.cos(phi2);
    final x = math.cos(phi1) * math.sin(phi2) -
        math.sin(phi1) * math.cos(phi2) * math.cos(deltaLambda);

    final deg = math.atan2(y, x) * 180.0 / math.pi;
    return (deg + 360.0) % 360.0;
  }

  String _compassDirection(double deg) {
    const dirs = ['Utara', 'Timur Laut', 'Timur', 'Tenggara', 'Selatan', 'Barat Daya', 'Barat', 'Barat Laut'];
    final idx = ((deg + 22.5) % 360) ~/ 45;
    return dirs[idx];
  }

  Future<void> _detectLocation() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        setState(() {
          _error = 'Layanan GPS tidak aktif. Silakan aktifkan lokasi perangkat.';
          _loading = false;
        });
        return;
      }

      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
        setState(() {
          _error = 'Izin lokasi ditolak. Aktifkan izin lokasi untuk menghitung arah kiblat.';
          _loading = false;
        });
        return;
      }

      final pos = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
      final bearing = _calculateBearing(pos.latitude, pos.longitude);
      final distMeters = Geolocator.distanceBetween(pos.latitude, pos.longitude, _kaabaLat, _kaabaLng);

      if (!mounted) return;
      setState(() {
        _lat = pos.latitude;
        _lng = pos.longitude;
        _qiblaBearing = bearing;
        _distanceKm = distMeters / 1000.0;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal membaca lokasi GPS: $e';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);
    final bearing = _qiblaBearing ?? 0.0;

    return Scaffold(
      backgroundColor: tokens.bgBase,
      appBar: AppBar(
        title: const Text('Arah Kiblat'),
        actions: [
          IconButton(
            tooltip: 'Perbarui GPS',
            icon: const Icon(Icons.my_location_rounded),
            onPressed: _detectLocation,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: _loading
            ? Center(child: CircularProgressIndicator(color: tokens.primary))
            : _error != null
                ? Center(
                    child: AppCard(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.location_off_outlined, size: 36, color: tokens.danger),
                          const SizedBox(height: 10),
                          Text(_error!, textAlign: TextAlign.center, style: TextStyle(color: tokens.textSecondary)),
                          const SizedBox(height: 12),
                          FilledButton.icon(
                            onPressed: _detectLocation,
                            icon: const Icon(Icons.refresh_rounded, size: 16),
                            label: const Text('Coba Lagi'),
                          ),
                        ],
                      ),
                    ),
                  )
                : Column(
                    children: [
                      AppCard(
                        color: tokens.primarySoft,
                        borderColor: tokens.borderColor,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Sudut Kiblat dari Utara',
                                  style: TextStyle(fontSize: 12, color: tokens.textSecondary),
                                ),
                                Text(
                                  '${bearing.toStringAsFixed(1)}° (${_compassDirection(bearing)})',
                                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: tokens.primary),
                                ),
                              ],
                            ),
                            AppBadge('${_distanceKm?.toStringAsFixed(0) ?? '-'} km', variant: AppBadgeVariant.primary),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      Expanded(
                        child: Center(
                          child: Container(
                            width: 240,
                            height: 240,
                            decoration: BoxDecoration(
                              color: tokens.bgSurface,
                              shape: BoxShape.circle,
                              border: Border.all(color: tokens.borderColor, width: 2),
                            ),
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Positioned(top: 10, child: Text('U', style: TextStyle(fontWeight: FontWeight.w800, color: tokens.danger))),
                                Positioned(bottom: 10, child: Text('S', style: TextStyle(fontWeight: FontWeight.w700, color: tokens.textMuted))),
                                Positioned(right: 12, child: Text('T', style: TextStyle(fontWeight: FontWeight.w700, color: tokens.textMuted))),
                                Positioned(left: 12, child: Text('B', style: TextStyle(fontWeight: FontWeight.w700, color: tokens.textMuted))),
                                Transform.rotate(
                                  angle: bearing * math.pi / 180.0,
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.navigation_rounded, size: 64, color: tokens.primary),
                                      const SizedBox(height: 18),
                                    ],
                                  ),
                                ),
                                CircleAvatar(
                                  radius: 16,
                                  backgroundColor: tokens.primarySoft,
                                  child: Icon(Icons.mosque_rounded, size: 16, color: tokens.primary),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      AppCard(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Koordinat Anda',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: tokens.textSecondary),
                            ),
                            Text(
                              '${_lat?.toStringAsFixed(4)}, ${_lng?.toStringAsFixed(4)}',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: tokens.textPrimary),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
      ),
    );
  }
}
