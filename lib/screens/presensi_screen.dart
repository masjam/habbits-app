import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_badge.dart';
import '../widgets/app_card.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/app_skeleton.dart';
import '../widgets/app_toast.dart';

class PresensiScreen extends StatefulWidget {
  const PresensiScreen({super.key});

  @override
  State<PresensiScreen> createState() => _PresensiScreenState();
}

class _PresensiScreenState extends State<PresensiScreen> {
  final _api = ApiService();
  final _picker = ImagePicker();
  bool _loading = true;
  bool _submitting = false;
  Map<String, dynamic>? _data;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await _api.getPresensi();
    if (!mounted) return;
    setState(() {
      _data = res?['data'] as Map<String, dynamic>?;
      _loading = false;
    });
  }

  bool get _gpsEnabled {
    final modes = _data?['attendance_modes'];
    if (modes is Map && modes.containsKey('gps')) {
      return modes['gps'] == true;
    }
    return true;
  }

  String _activeAltModesLabel() {
    final modes = (_data?['attendance_modes'] as Map?) ?? const {};
    final active = <String>[];
    if (modes['rfid'] == true) active.add('RFID');
    if (modes['fingerprint'] == true) active.add('Fingerprint');
    return active.isEmpty ? 'metode lain yang aktif' : active.join(' / ');
  }

  Future<Position?> _getLocation() async {
    final enabled = await Geolocator.isLocationServiceEnabled();
    if (!enabled) {
      if (mounted) AppToast.show(context, 'Layanan GPS perangkat tidak aktif.', isError: true);
      return null;
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
      if (mounted) {
        AppToast.show(context, 'Izin lokasi diperlukan untuk presensi GPS.', isError: true);
      }
      return null;
    }
    return Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
  }

  Future<String?> _takeSelfieBase64() async {
    final file = await _picker.pickImage(
      source: ImageSource.camera,
      preferredCameraDevice: CameraDevice.front,
      imageQuality: 70,
      maxWidth: 960,
    );
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    return 'data:image/jpeg;base64,${base64Encode(bytes)}';
  }

  Future<void> _doCheckIn() async {
    if (!_gpsEnabled) {
      AppToast.show(context, 'Presensi GPS sedang dinonaktifkan oleh admin.', isError: true);
      return;
    }
    final notesCtrl = TextEditingController();
    final pos = await _getLocation();
    if (pos == null) return;
    final photo = await _takeSelfieBase64();
    if (photo == null) return;

    setState(() => _submitting = true);
    var res = await _api.checkInPresensi(latitude: pos.latitude, longitude: pos.longitude, photoBase64: photo);

    if (mounted && res['success'] != true && (res['message']?.toString().contains('terlambat') ?? false)) {
      setState(() => _submitting = false);
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Alasan Keterlambatan'),
          content: TextField(controller: notesCtrl, decoration: const InputDecoration(labelText: 'Tuliskan alasan')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Kirim')),
          ],
        ),
      );
      if (ok == true && notesCtrl.text.trim().isNotEmpty) {
        setState(() => _submitting = true);
        res = await _api.checkInPresensi(
          latitude: pos.latitude,
          longitude: pos.longitude,
          photoBase64: photo,
          lateReason: notesCtrl.text.trim(),
        );
      }
    }

    if (!mounted) return;
    setState(() => _submitting = false);
    final ok = res['success'] == true;
    AppToast.show(context, (res['message'] ?? '').toString(), isSuccess: ok, isError: !ok);
    if (ok) _load();
  }

  Future<void> _doCheckOut() async {
    if (!_gpsEnabled) {
      AppToast.show(context, 'Presensi GPS sedang dinonaktifkan oleh admin.', isError: true);
      return;
    }
    final reasonCtrl = TextEditingController();
    final pos = await _getLocation();
    if (pos == null) return;
    final photo = await _takeSelfieBase64();
    if (photo == null) return;

    setState(() => _submitting = true);
    var res = await _api.checkOutPresensi(latitude: pos.latitude, longitude: pos.longitude, photoBase64: photo);

    if (mounted && res['success'] != true && (res['message']?.toString().contains('mendahului') ?? false)) {
      setState(() => _submitting = false);
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Alasan Pulang Mendahului'),
          content: TextField(controller: reasonCtrl, decoration: const InputDecoration(labelText: 'Tuliskan alasan')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Kirim')),
          ],
        ),
      );
      if (ok == true && reasonCtrl.text.trim().isNotEmpty) {
        setState(() => _submitting = true);
        res = await _api.checkOutPresensi(
          latitude: pos.latitude,
          longitude: pos.longitude,
          photoBase64: photo,
          earlyDepartureReason: reasonCtrl.text.trim(),
        );
      }
    }

    if (!mounted) return;
    setState(() => _submitting = false);
    final ok = res['success'] == true;
    AppToast.show(context, (res['message'] ?? '').toString(), isSuccess: ok, isError: !ok);
    if (ok) _load();
  }

  Future<void> _showPermitDialog() async {
    String status = 'izin';
    final notesCtrl = TextEditingController();
    final dateStr = DateFormat('yyyy-MM-dd').format(DateTime.now());

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Pengajuan Izin / Sakit'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                value: status,
                decoration: const InputDecoration(labelText: 'Jenis'),
                items: const [
                  DropdownMenuItem(value: 'izin', child: Text('Izin')),
                  DropdownMenuItem(value: 'sakit', child: Text('Sakit')),
                  DropdownMenuItem(value: 'dinas_luar', child: Text('Dinas Luar')),
                ],
                onChanged: (v) {
                  if (v != null) setDialogState(() => status = v);
                },
              ),
              const SizedBox(height: 12),
              TextField(controller: notesCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Keterangan')),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(ctx);
                final res = await _api.submitPermit(date: dateStr, status: status, notes: notesCtrl.text.trim());
                if (!mounted) return;
                final ok = res['success'] == true;
                AppToast.show(context, (res['message'] ?? '').toString(), isSuccess: ok, isError: !ok);
                if (ok) _load();
              },
              child: const Text('Ajukan'),
            ),
          ],
        ),
      ),
    );
  }

  (String, AppBadgeVariant) _statusBadge(String? status) => switch (status) {
        'hadir' => ('Hadir', AppBadgeVariant.success),
        'terlambat' => ('Terlambat', AppBadgeVariant.warning),
        'dinas_luar' => ('Dinas Luar', AppBadgeVariant.info),
        'izin' => ('Izin', AppBadgeVariant.neutral),
        'sakit' => ('Sakit', AppBadgeVariant.danger),
        _ => (status ?? '-', AppBadgeVariant.neutral),
      };

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);
    final today = _data?['todayAttendance'] as Map<String, dynamic>?;
    final history = (_data?['monthlyAttendances'] as List?) ?? [];
    final gpsOn = _gpsEnabled;

    return Scaffold(
      backgroundColor: tokens.bgBase,
      appBar: AppBar(title: const Text('Presensi Pegawai')),
      body: _loading
          ? ListView(
              padding: const EdgeInsets.all(14),
              children: const [
                AppSkeletonCard(lines: 3),
                SizedBox(height: 10),
                AppSkeletonCard(lines: 3),
              ],
            )
          : _data == null
              ? AppErrorState(message: 'Gagal memuat data presensi.', onRetry: _load)
              : RefreshIndicator(
                  onRefresh: _load,
                  color: tokens.primary,
                  child: ListView(
                    padding: const EdgeInsets.all(14),
                    children: [
                      if (!gpsOn) ...[
                        AppCard(
                          color: tokens.warning.withOpacity(0.12),
                          borderColor: tokens.warning.withOpacity(0.4),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(Icons.location_disabled_rounded, size: 18, color: tokens.warning),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Presensi GPS dinonaktifkan pada pengaturan server. Gunakan ${_activeAltModesLabel()} untuk absen masuk/pulang.',
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: tokens.textPrimary),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                      AppCard(
                        color: tokens.primarySoft,
                        borderColor: tokens.borderColor,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  _data!['serverDate']?.toString() ?? 'Hari Ini',
                                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: tokens.primary),
                                ),
                                AppBadge(
                                  gpsOn ? 'GPS Aktif' : 'GPS Nonaktif',
                                  variant: gpsOn ? AppBadgeVariant.success : AppBadgeVariant.warning,
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: Text('Masuk: ${today?['time_in'] ?? '--:--'}',
                                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: tokens.textPrimary)),
                                ),
                                Expanded(
                                  child: Text('Pulang: ${today?['time_out'] ?? '--:--'}',
                                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: tokens.textPrimary)),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            if (gpsOn) ...[
                              Row(
                                children: [
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      onPressed: _submitting || today?['time_in'] != null ? null : _doCheckIn,
                                      icon: const Icon(Icons.login_rounded, size: 16),
                                      label: const Text('Masuk'),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      onPressed: _submitting || today?['time_in'] == null || today?['time_out'] != null
                                          ? null
                                          : _doCheckOut,
                                      icon: const Icon(Icons.logout_rounded, size: 16),
                                      label: const Text('Pulang'),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                            ],
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton(
                                onPressed: _submitting ? null : _showPermitDialog,
                                child: const Text('Ajukan Izin / Sakit / Dinas Luar'),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Riwayat Bulan Ini',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: tokens.textPrimary),
                      ),
                      const SizedBox(height: 8),
                      if (history.isEmpty)
                        const AppEmptyState(
                          title: 'Belum Ada Presensi',
                          message: 'Belum ada catatan presensi di bulan ini.',
                          icon: Icons.fingerprint_rounded,
                        )
                      else
                        for (final a in history) ...[
                          Builder(
                            builder: (_) {
                              final (label, variant) = _statusBadge(a['status']?.toString());
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: AppCard(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              a['date']?.toString() ?? '-',
                                              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: tokens.textPrimary),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              'Masuk: ${a['time_in'] ?? '-'} • Pulang: ${a['time_out'] ?? '-'}',
                                              style: TextStyle(fontSize: 11.5, color: tokens.textSecondary),
                                            ),
                                          ],
                                        ),
                                      ),
                                      AppBadge(label, variant: variant),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                    ],
                  ),
                ),
    );
  }
}
