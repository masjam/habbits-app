import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

class QuranRecapScreen extends StatefulWidget {
  const QuranRecapScreen({super.key});

  @override
  State<QuranRecapScreen> createState() => _QuranRecapScreenState();
}

class _QuranRecapScreenState extends State<QuranRecapScreen> {
  final _api = ApiService();
  bool _loading = true;
  String _periode = 'bulan';
  List<dynamic> _rows = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await _api.getQuranRecap(periode: _periode);
    if (!mounted) return;
    setState(() {
      _rows = (res?['data']?['recapData'] as List?) ?? [];
      _loading = false;
    });
  }

  String _formatDetails(dynamic details) {
    if (details is! Map) return '-';
    final awal = '${details['surat_awal'] ?? '-'} (${details['ayat_awal'] ?? '-'})';
    final akhir = '${details['surat_akhir'] ?? '-'} (${details['ayat_akhir'] ?? '-'})';
    return '$awal → $akhir';
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);

    return Scaffold(
      backgroundColor: tokens.bgBase,
      appBar: AppBar(title: const Text('Rekap Al-Qur\'an')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'bulan', label: Text('Bulan')),
                ButtonSegment(value: 'semester', label: Text('Semester')),
                ButtonSegment(value: 'tahun', label: Text('Tahun')),
              ],
              selected: {_periode},
              onSelectionChanged: (s) {
                setState(() => _periode = s.first);
                _load();
              },
            ),
          ),
          Expanded(
            child: _loading
                ? Center(child: CircularProgressIndicator(color: tokens.primary))
                : _rows.isEmpty
                    ? Center(child: Text('Belum ada catatan Al-Qur\'an pada periode ini.', style: TextStyle(color: tokens.textMuted)))
                    : RefreshIndicator(
                        onRefresh: _load,
                        color: tokens.primary,
                        child: ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _rows.length,
                          itemBuilder: (context, index) {
                            final row = _rows[index] as Map<String, dynamic>;
                            return Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: tokens.bgSurface,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: tokens.borderSubtle),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    row['tanggal']?.toString() ?? '-',
                                    style: TextStyle(fontWeight: FontWeight.w700, color: tokens.primary),
                                  ),
                                  const SizedBox(height: 6),
                                  if (row['tilawah'] != null)
                                    Text('Tilawah: ${_formatDetails(row['tilawah'])}',
                                        style: TextStyle(fontSize: 13, color: tokens.textPrimary)),
                                  if (row['murojaah'] != null)
                                    Text('Murojaah: ${_formatDetails(row['murojaah'])}',
                                        style: TextStyle(fontSize: 13, color: tokens.textSecondary)),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}
