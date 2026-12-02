import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

class TeacherAdministrationsScreen extends StatefulWidget {
  const TeacherAdministrationsScreen({super.key});

  @override
  State<TeacherAdministrationsScreen> createState() => _TeacherAdministrationsScreenState();
}

class _TeacherAdministrationsScreenState extends State<TeacherAdministrationsScreen> {
  final _api = ApiService();
  bool _loading = true;
  Map<String, dynamic>? _data;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await _api.getTeacherAdministrations();
    if (!mounted) return;
    setState(() {
      _data = res?['data'] as Map<String, dynamic>?;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);
    final docs = (_data?['documents']?['data'] as List?) ?? [];
    final stats = (_data?['stats'] as Map<String, dynamic>?) ?? {};
    final progress = (_data?['checklistProgress'] as Map<String, dynamic>?) ?? {};

    return Scaffold(
      backgroundColor: tokens.bgBase,
      appBar: AppBar(title: const Text('Administrasi Guru')),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: tokens.primary))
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
                          '${_data?['currentAcademicYear'] ?? '-'} • Semester ${_data?['currentSemester'] ?? '-'}',
                          style: TextStyle(fontWeight: FontWeight.w700, color: tokens.primary),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Wajib: ${progress['completed_count'] ?? 0} / ${progress['total_mandatory'] ?? 0} • Disetujui: ${stats['approved'] ?? 0} • Revisi: ${stats['revision'] ?? 0}',
                          style: TextStyle(fontSize: 13, color: tokens.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (docs.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: Center(child: Text('Belum ada berkas administrasi.', style: TextStyle(color: tokens.textMuted))),
                    )
                  else
                    ...docs.map((d) => Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          decoration: BoxDecoration(
                            color: tokens.bgSurface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: tokens.borderSubtle),
                          ),
                          child: ListTile(
                            title: Text(d['title']?.toString() ?? '-',
                                style: TextStyle(fontWeight: FontWeight.w700, color: tokens.textPrimary)),
                            subtitle: Text(
                              '${d['category'] ?? '-'} • ${d['subject'] ?? '-'}',
                              style: TextStyle(fontSize: 12.5, color: tokens.textSecondary),
                            ),
                            trailing: Chip(label: Text(d['status']?.toString() ?? '-')),
                          ),
                        )),
                ],
              ),
            ),
    );
  }
}
