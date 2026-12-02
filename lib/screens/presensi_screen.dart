import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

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

  Future<Position?> _getLocation() async {
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Izin lokasi diperlukan untuk presensi.'), backgroundColor: Colors.red),
        );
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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(res['message'] ?? ''),
        backgroundColor: res['success'] == true ? AppThemeTokens.of(context).primary : Colors.red,
      ),
    );
    if (res['success'] == true) _load();
  }

  Future<void> _doCheckOut() async {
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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(res['message'] ?? ''),
        backgroundColor: res['success'] == true ? AppThemeTokens.of(context).primary : Colors.red,
      ),
    );
    if (res['success'] == true) _load();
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
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['message'] ?? '')));
                if (res['success'] == true) _load();
              },
              child: const Text('Ajukan'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);
    final today = _data?['todayAttendance'] as Map<String, dynamic>?;
    final history = (_data?['monthlyAttendances'] as List?) ?? [];

    return Scaffold(
      backgroundColor: tokens.bgBase,
      appBar: AppBar(title: const Text('Presensi Pegawai')),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: tokens.primary))
          : _data == null
              ? Center(child: ElevatedButton(onPressed: _load, child: const Text('Coba Lagi')))
              : RefreshIndicator(
                  onRefresh: _load,
                  color: tokens.primary,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: tokens.primarySoft,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: tokens.borderColor),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _data!['serverDate']?.toString() ?? 'Hari Ini',
                              style: TextStyle(fontWeight: FontWeight.w700, color: tokens.primary),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: Text('Masuk: ${today?['time_in'] ?? '--:--'}',
                                      style: TextStyle(fontWeight: FontWeight.w600, color: tokens.textPrimary)),
                                ),
                                Expanded(
                                  child: Text('Pulang: ${today?['time_out'] ?? '--:--'}',
                                      style: TextStyle(fontWeight: FontWeight.w600, color: tokens.textPrimary)),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                Expanded(
                                  child: ElevatedButton.icon(
                                    onPressed: _submitting || today?['time_in'] != null ? null : _doCheckIn,
                                    icon: const Icon(Icons.login_rounded, size: 18),
                                    label: const Text('Masuk'),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: ElevatedButton.icon(
                                    onPressed: _submitting || today?['time_in'] == null || today?['time_out'] != null
                                        ? null
                                        : _doCheckOut,
                                    icon: const Icon(Icons.logout_rounded, size: 18),
                                    label: const Text('Pulang'),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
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
                      const SizedBox(height: 18),
                      Text('Riwayat Bulan Ini',
                          style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: tokens.textPrimary)),
                      const SizedBox(height: 8),
                      ...history.map((a) => Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            decoration: BoxDecoration(
                              color: tokens.bgSurface,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: tokens.borderSubtle),
                            ),
                            child: ListTile(
                              title: Text(a['date']?.toString() ?? '-',
                                  style: TextStyle(fontWeight: FontWeight.w700, color: tokens.textPrimary)),
                              subtitle: Text(
                                'Masuk: ${a['time_in'] ?? '-'} • Pulang: ${a['time_out'] ?? '-'}',
                                style: TextStyle(fontSize: 12.5, color: tokens.textSecondary),
                              ),
                              trailing: Chip(label: Text(a['status']?.toString() ?? '-')),
                            ),
                          )),
                    ],
                  ),
                ),
    );
  }
}
