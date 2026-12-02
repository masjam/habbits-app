import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

class KpiScreen extends StatefulWidget {
  const KpiScreen({super.key});

  @override
  State<KpiScreen> createState() => _KpiScreenState();
}

class _KpiScreenState extends State<KpiScreen> {
  final _api = ApiService();
  bool _loading = true;
  List<dynamic> _evaluations = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await _api.getMyKpi();
    if (!mounted) return;
    setState(() {
      _evaluations = (res?['data']?['evaluations'] as List?) ?? [];
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);

    return Scaffold(
      backgroundColor: tokens.bgBase,
      appBar: AppBar(title: const Text('Penilaian Kinerja (KPI)')),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: tokens.primary))
          : _evaluations.isEmpty
              ? Center(child: Text('Belum ada hasil KPI yang dipublikasikan.', style: TextStyle(color: tokens.textMuted)))
              : RefreshIndicator(
                  onRefresh: _load,
                  color: tokens.primary,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _evaluations.length,
                    itemBuilder: (context, index) {
                      final e = _evaluations[index] as Map<String, dynamic>;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: tokens.bgSurface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: tokens.borderSubtle),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    e['period_display']?.toString() ?? '-',
                                    style: TextStyle(fontWeight: FontWeight.w700, color: tokens.textPrimary),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: tokens.primarySoft,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Text(
                                    '${e['final_score'] ?? 0} (${e['predicate'] ?? '-'})',
                                    style: TextStyle(fontWeight: FontWeight.w800, color: tokens.primary, fontSize: 12.5),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text('Penilai: ${e['evaluator_name'] ?? '-'}',
                                style: TextStyle(fontSize: 12.5, color: tokens.textSecondary)),
                            if (e['notes'] != null && e['notes'].toString().isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text('Catatan: ${e['notes']}',
                                    style: TextStyle(fontSize: 13, color: tokens.textPrimary)),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
