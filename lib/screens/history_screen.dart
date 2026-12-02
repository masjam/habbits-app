import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final ApiService _apiService = ApiService();
  bool _isLoading = true;
  List<dynamic> _historyData = [];
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchHistory();
  }

  Future<void> _fetchHistory() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final data = await _apiService.getHistory();
      if (!mounted) return;
      setState(() {
        _historyData = data;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Gagal memuat riwayat: $e';
        _isLoading = false;
      });
    }
  }

  String _formatDate(String dateStr) {
    try {
      return DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(DateTime.parse(dateStr));
    } catch (e) {
      return dateStr;
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);

    return Scaffold(
      backgroundColor: tokens.bgBase,
      body: _buildBody(tokens),
    );
  }

  Widget _buildBody(AppThemeTokens tokens) {
    if (_isLoading) {
      return Center(child: CircularProgressIndicator(color: tokens.primary));
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 48, color: Colors.red),
              const SizedBox(height: 16),
              Text(_errorMessage!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.red)),
              const SizedBox(height: 16),
              ElevatedButton(onPressed: _fetchHistory, child: const Text('Coba Lagi')),
            ],
          ),
        ),
      );
    }

    if (_historyData.isEmpty) {
      return Center(
        child: Text('Belum ada riwayat habit.', style: TextStyle(fontSize: 15, color: tokens.textMuted)),
      );
    }

    return RefreshIndicator(
      onRefresh: _fetchHistory,
      color: tokens.primary,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _historyData.length,
        itemBuilder: (context, index) {
          final item = _historyData[index];
          final dateStr = item['tanggal'] ?? '';
          final totalScore = item['total_skor'] ?? 0;

          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: tokens.bgSurface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: tokens.borderSubtle),
            ),
            child: ListTile(
              onTap: () => _showHistoryDetail(dateStr),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              leading: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: tokens.primarySoft, shape: BoxShape.circle),
                child: Icon(Icons.calendar_today, size: 20, color: tokens.primary),
              ),
              title: Text(
                _formatDate(dateStr),
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5, color: tokens.textPrimary),
              ),
              trailing: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(color: tokens.primary, borderRadius: BorderRadius.circular(20)),
                child: Text(
                  'Skor: $totalScore',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12.5),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _showHistoryDetail(String date) {
    final tokens = AppThemeTokens.of(context);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: tokens.bgSurface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        expand: false,
        builder: (context, _) => HistoryDetailSheet(date: date),
      ),
    );
  }
}

class HistoryDetailSheet extends StatefulWidget {
  final String date;
  const HistoryDetailSheet({super.key, required this.date});

  @override
  State<HistoryDetailSheet> createState() => _HistoryDetailSheetState();
}

class _HistoryDetailSheetState extends State<HistoryDetailSheet> {
  final ApiService _apiService = ApiService();
  bool _isLoading = true;
  List<dynamic> _details = [];
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchDetail();
  }

  Future<void> _fetchDetail() async {
    final data = await _apiService.getHistoryDetail(widget.date);
    if (!mounted) return;
    if (data != null) {
      setState(() {
        _details = data['details'] ?? [];
        _isLoading = false;
      });
    } else {
      setState(() {
        _errorMessage = 'Gagal memuat detail riwayat';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);

    if (_isLoading) {
      return Center(child: CircularProgressIndicator(color: tokens.primary));
    }

    if (_errorMessage != null) {
      return Center(child: Text(_errorMessage!, style: const TextStyle(color: Colors.red)));
    }

    return Column(
      children: [
        Container(
          margin: const EdgeInsets.symmetric(vertical: 12),
          width: 40,
          height: 4,
          decoration: BoxDecoration(color: tokens.borderColor, borderRadius: BorderRadius.circular(2)),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Text(
            'Detail Habit: ${DateFormat('d MMM yyyy', 'id_ID').format(DateTime.parse(widget.date))}',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: tokens.textPrimary),
          ),
        ),
        Divider(color: tokens.borderSubtle),
        Expanded(
          child: ListView.builder(
            itemCount: _details.length,
            itemBuilder: (context, index) {
              final detail = _details[index];
              final isDone = detail['is_done'] == true;
              return ListTile(
                leading: Icon(
                  isDone ? Icons.check_circle : Icons.cancel,
                  color: isDone ? tokens.primary : Colors.red.shade300,
                ),
                title: Text(
                  detail['nama_habit'] ?? '',
                  style: TextStyle(
                    decoration: isDone ? null : TextDecoration.lineThrough,
                    color: isDone ? tokens.textPrimary : tokens.textMuted,
                  ),
                ),
                trailing: isDone
                    ? Text('+${detail['skor_diperoleh']}', style: TextStyle(fontWeight: FontWeight.bold, color: tokens.primary))
                    : Text('0', style: TextStyle(color: tokens.textMuted)),
              );
            },
          ),
        ),
      ],
    );
  }
}
