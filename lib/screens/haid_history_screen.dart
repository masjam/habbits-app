import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_card.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/app_skeleton.dart';

class HaidHistoryScreen extends StatefulWidget {
  const HaidHistoryScreen({super.key});

  @override
  State<HaidHistoryScreen> createState() => _HaidHistoryScreenState();
}

class _HaidHistoryScreenState extends State<HaidHistoryScreen> {
  final _apiService = ApiService();
  bool _isLoading = true;
  List<dynamic> _historyLogs = [];

  @override
  void initState() {
    super.initState();
    _fetchHistory();
  }

  Future<void> _fetchHistory() async {
    setState(() => _isLoading = true);
    final logs = await _apiService.getHaidHistory();
    if (mounted) {
      setState(() {
        _historyLogs = logs;
        _isLoading = false;
      });
    }
  }

  Future<void> _editLog(Map<String, dynamic> log) async {
    DateTime? startDate = DateTime.tryParse(log['waktu_mulai'] ?? '');
    DateTime? endDate = log['waktu_selesai'] != null ? DateTime.tryParse(log['waktu_selesai']) : null;

    if (startDate == null) return;

    await showDialog(
      context: context,
      builder: (context) => _EditHaidDialog(
        logId: log['id'],
        initialStartDate: startDate,
        initialEndDate: endDate,
        apiService: _apiService,
      ),
    );
    
    // Refresh history after edit
    _fetchHistory();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat Haid')),
      body: _isLoading
          ? ListView(
              padding: const EdgeInsets.all(16),
              children: const [
                AppSkeletonCard(lines: 2),
                SizedBox(height: 12),
                AppSkeletonCard(lines: 2),
              ],
            )
          : _historyLogs.isEmpty
              ? const AppEmptyState(
                  title: 'Belum Ada Catatan',
                  message: 'Belum ada catatan riwayat haid yang tersimpan.',
                  icon: Icons.water_drop_outlined,
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _historyLogs.length,
                  itemBuilder: (context, index) {
                    final log = _historyLogs[index];
                    final start = DateTime.tryParse(log['waktu_mulai'] ?? '');
                    final end = log['waktu_selesai'] != null ? DateTime.tryParse(log['waktu_selesai']) : null;

                    final startStr = start != null ? DateFormat('dd MMM yyyy').format(start) : '-';
                    final endStr = end != null ? DateFormat('dd MMM yyyy').format(end) : 'Sedang berlangsung';

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: AppCard(
                        padding: EdgeInsets.zero,
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: tokens.primarySoft,
                            child: Icon(Icons.water_drop, color: tokens.primary),
                          ),
                          title: Text('$startStr  -  $endStr', style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Text(
                            end != null && start != null
                                ? '${end.difference(start).inDays + 1} hari'
                                : 'Berlangsung',
                          ),
                          trailing: IconButton(
                            icon: Icon(Icons.edit, color: tokens.textMuted),
                            onPressed: () => _editLog(log),
                          ),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}

class _EditHaidDialog extends StatefulWidget {
  final int logId;
  final DateTime initialStartDate;
  final DateTime? initialEndDate;
  final ApiService apiService;

  const _EditHaidDialog({
    required this.logId,
    required this.initialStartDate,
    required this.initialEndDate,
    required this.apiService,
  });

  @override
  State<_EditHaidDialog> createState() => _EditHaidDialogState();
}

class _EditHaidDialogState extends State<_EditHaidDialog> {
  late DateTime _startDate;
  DateTime? _endDate;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _startDate = widget.initialStartDate;
    _endDate = widget.initialEndDate;
  }

  Future<void> _selectDate(BuildContext context, bool isStart) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isStart ? _startDate : (_endDate ?? DateTime.now()),
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          _startDate = picked;
          if (_endDate != null && _endDate!.isBefore(_startDate)) {
            _endDate = _startDate; // Ensure end date is not before start
          }
        } else {
          _endDate = picked;
        }
      });
    }
  }

  Future<void> _save() async {
    setState(() => _isSubmitting = true);
    
    final startStr = DateFormat('yyyy-MM-dd').format(_startDate);
    final endStr = _endDate != null ? DateFormat('yyyy-MM-dd').format(_endDate!) : null;

    final result = await widget.apiService.updateHaidLog(widget.logId, startStr, endStr);

    if (mounted) {
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result['message']),
          backgroundColor: result['success'] ? Colors.green : Colors.red,
        ),
      );
      if (result['success']) {
        Navigator.pop(context, true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit Riwayat Haid'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Tanggal Mulai', style: TextStyle(fontSize: 12, color: Colors.grey)),
            subtitle: Text(DateFormat('dd MMMM yyyy').format(_startDate), style: const TextStyle(fontSize: 16, color: Colors.black87)),
            trailing: const Icon(Icons.calendar_month),
            onTap: () => _selectDate(context, true),
          ),
          const Divider(),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Tanggal Selesai', style: TextStyle(fontSize: 12, color: Colors.grey)),
            subtitle: Text(_endDate != null ? DateFormat('dd MMMM yyyy').format(_endDate!) : 'Belum selesai', style: const TextStyle(fontSize: 16, color: Colors.black87)),
            trailing: const Icon(Icons.calendar_month),
            onTap: () => _selectDate(context, false),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: _isSubmitting ? null : _save,
          style: ElevatedButton.styleFrom(backgroundColor: Colors.pink.shade400, foregroundColor: Colors.white),
          child: _isSubmitting 
              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
              : const Text('Simpan'),
        ),
      ],
    );
  }
}
