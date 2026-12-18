import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_badge.dart';
import '../widgets/app_card.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/app_skeleton.dart';
import '../widgets/app_toast.dart';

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

  Future<void> _deleteItem(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Berkas?'),
        content: const Text('Berkas administrasi yang dihapus tidak dapat dikembalikan.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    final res = await _api.deleteTeacherAdministration(id);
    if (!mounted) return;
    final ok = res['success'] == true;
    AppToast.show(context, (res['message'] ?? '').toString(), isSuccess: ok, isError: !ok);
    if (ok) _load();
  }

  (String, AppBadgeVariant) _statusBadge(String status) => switch (status.toLowerCase()) {
        'approved' || 'verified' => ('Disetujui', AppBadgeVariant.success),
        'revision' => ('Revisi', AppBadgeVariant.danger),
        _ => ('Menunggu', AppBadgeVariant.warning),
      };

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
          ? ListView(
              padding: const EdgeInsets.all(14),
              children: const [
                AppSkeletonCard(lines: 2),
                SizedBox(height: 10),
                AppSkeletonCard(lines: 3),
              ],
            )
          : RefreshIndicator(
              onRefresh: _load,
              color: tokens.primary,
              child: ListView(
                padding: const EdgeInsets.all(14),
                children: [
                  AppCard(
                    color: tokens.primarySoft,
                    borderColor: tokens.borderColor,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${_data?['currentAcademicYear'] ?? '-'} • Semester ${_data?['currentSemester'] ?? '-'}',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: tokens.primary),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Wajib: ${progress['completed_count'] ?? 0} / ${progress['total_mandatory'] ?? 0} • Disetujui: ${stats['approved'] ?? 0} • Revisi: ${stats['revision'] ?? 0}',
                          style: TextStyle(fontSize: 12, color: tokens.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (docs.isEmpty)
                    const AppEmptyState(
                      title: 'Belum Ada Berkas',
                      message: 'Belum ada berkas administrasi guru pada semester ini.',
                      icon: Icons.assignment_outlined,
                    )
                  else
                    for (final d in docs) ...[
                      Builder(
                        builder: (_) {
                          final id = (d['id'] as num?)?.toInt();
                          final rawStatus = (d['status'] ?? 'pending').toString();
                          final (label, variant) = _statusBadge(rawStatus);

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
                                          d['title']?.toString() ?? '-',
                                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: tokens.textPrimary),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${d['subject'] ?? '-'} • ${d['grade_level'] ?? '-'}',
                                          style: TextStyle(fontSize: 11.5, color: tokens.textSecondary),
                                        ),
                                      ],
                                    ),
                                  ),
                                  AppBadge(label, variant: variant),
                                  if (id != null && rawStatus != 'approved')
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      icon: Icon(Icons.delete_outline_rounded, size: 18, color: tokens.danger),
                                      onPressed: () => _deleteItem(id),
                                    ),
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
