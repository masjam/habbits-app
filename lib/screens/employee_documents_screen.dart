import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_badge.dart';
import '../widgets/app_card.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/app_skeleton.dart';
import '../widgets/app_toast.dart';

class EmployeeDocumentsScreen extends StatefulWidget {
  const EmployeeDocumentsScreen({super.key});

  @override
  State<EmployeeDocumentsScreen> createState() => _EmployeeDocumentsScreenState();
}

class _EmployeeDocumentsScreenState extends State<EmployeeDocumentsScreen> {
  final _api = ApiService();
  bool _loading = true;
  List<dynamic> _docs = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await _api.getEmployeeDocuments();
    if (!mounted) return;
    setState(() {
      _docs = (res?['data'] as List?) ?? [];
      _loading = false;
    });
  }

  Future<void> _deleteDoc(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Dokumen?'),
        content: const Text('Dokumen arsip yang dihapus tidak dapat dikembalikan.'),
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
    final res = await _api.deleteEmployeeDocument(id);
    if (!mounted) return;
    final ok = res['success'] == true;
    AppToast.show(context, (res['message'] ?? '').toString(), isSuccess: ok, isError: !ok);
    if (ok) _load();
  }

  (String, AppBadgeVariant) _statusBadge(String status) => switch (status.toLowerCase()) {
        'verified' || 'approved' => ('Terverifikasi', AppBadgeVariant.success),
        'rejected' => ('Ditolak', AppBadgeVariant.danger),
        _ => ('Menunggu', AppBadgeVariant.warning),
      };

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);

    return Scaffold(
      backgroundColor: tokens.bgBase,
      appBar: AppBar(title: const Text('Arsip Kepegawaian (E-Filing)')),
      body: _loading
          ? ListView(
              padding: const EdgeInsets.all(14),
              children: const [
                AppSkeletonCard(lines: 2),
                SizedBox(height: 10),
                AppSkeletonCard(lines: 2),
              ],
            )
          : _docs.isEmpty
              ? AppEmptyState(
                  title: 'Belum Ada Dokumen Arsip',
                  message: 'Dokumen kepegawaian Anda akan tampil di sini.',
                  icon: Icons.folder_shared_outlined,
                  actionLabel: 'Muat Ulang',
                  onAction: _load,
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  color: tokens.primary,
                  child: ListView.separated(
                    padding: const EdgeInsets.all(14),
                    itemCount: _docs.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final d = _docs[index] as Map<String, dynamic>;
                      final id = (d['id'] as num?)?.toInt();
                      final rawStatus = (d['status'] ?? (d['is_verified'] == true ? 'verified' : 'pending')).toString();
                      final (label, variant) = _statusBadge(rawStatus);

                      return AppCard(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: tokens.primarySoft,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(Icons.description_outlined, size: 18, color: tokens.primary),
                            ),
                            const SizedBox(width: 10),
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
                                    '${d['document_type'] ?? '-'} • ${d['document_year'] ?? '-'}',
                                    style: TextStyle(fontSize: 11.5, color: tokens.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                            AppBadge(label, variant: variant),
                            if (id != null && rawStatus != 'verified')
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                icon: Icon(Icons.delete_outline_rounded, size: 18, color: tokens.danger),
                                onPressed: () => _deleteDoc(id),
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
