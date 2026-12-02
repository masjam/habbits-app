import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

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

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);

    return Scaffold(
      backgroundColor: tokens.bgBase,
      appBar: AppBar(title: const Text('Arsip Kepegawaian (E-Filing)')),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: tokens.primary))
          : _docs.isEmpty
              ? Center(child: Text('Belum ada dokumen arsip.', style: TextStyle(color: tokens.textMuted)))
              : RefreshIndicator(
                  onRefresh: _load,
                  color: tokens.primary,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _docs.length,
                    itemBuilder: (context, index) {
                      final d = _docs[index] as Map<String, dynamic>;
                      final status = (d['status'] ?? (d['is_verified'] == true ? 'verified' : 'pending')).toString();
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(
                          color: tokens.bgSurface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: tokens.borderSubtle),
                        ),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: tokens.primarySoft,
                            child: Icon(Icons.description_outlined, color: tokens.primary),
                          ),
                          title: Text(d['title']?.toString() ?? '-',
                              style: TextStyle(fontWeight: FontWeight.w700, color: tokens.textPrimary)),
                          subtitle: Text(
                            '${d['document_type'] ?? '-'} • ${d['document_year'] ?? '-'}',
                            style: TextStyle(fontSize: 12.5, color: tokens.textSecondary),
                          ),
                          trailing: Chip(label: Text(status)),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
