import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

class VouchersScreen extends StatefulWidget {
  const VouchersScreen({super.key});

  @override
  State<VouchersScreen> createState() => _VouchersScreenState();
}

class _VouchersScreenState extends State<VouchersScreen> {
  final _api = ApiService();
  bool _loading = true;
  bool _submitting = false;
  String? _selectedPeriod;
  Map<String, dynamic>? _data;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load([String? period]) async {
    setState(() => _loading = true);
    final res = await _api.getVouchers(period: period ?? _selectedPeriod);
    if (!mounted) return;
    setState(() {
      _data = res?['data'] as Map<String, dynamic>?;
      _selectedPeriod = _data?['selectedPeriod']?.toString();
      _loading = false;
    });
  }

  Future<void> _handleAction(Future<Map<String, dynamic>> Function() action) async {
    setState(() => _submitting = true);
    final res = await action();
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

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);
    final currentVoucher = _data?['currentVoucher'] as Map<String, dynamic>?;
    final history = (_data?['voucherHistory'] as List?) ?? [];
    final periods = (_data?['availablePeriods'] as List?) ?? [];
    final coopBalance = (_data?['userCoopBalance'] as num?)?.toDouble() ?? 0;

    return Scaffold(
      backgroundColor: tokens.bgBase,
      appBar: AppBar(title: const Text('Voucher Apresiasi Habit')),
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
                      if (periods.isNotEmpty)
                        DropdownButtonFormField<String>(
                          value: _selectedPeriod,
                          decoration: const InputDecoration(labelText: 'Periode'),
                          items: periods
                              .map((p) => DropdownMenuItem<String>(
                                    value: p['period'].toString(),
                                    child: Text(p['label'].toString()),
                                  ))
                              .toList(),
                          onChanged: (val) {
                            if (val != null) _load(val);
                          },
                        ),
                      const SizedBox(height: 14),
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
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Pencapaian ${_data!['periodName'] ?? ''}',
                                  style: TextStyle(fontWeight: FontWeight.w700, color: tokens.primary),
                                ),
                                Text(
                                  '${_data!['achievedPercentage'] ?? 0}% / ${_data!['targetPercentage'] ?? 0}%',
                                  style: TextStyle(fontWeight: FontWeight.w800, color: tokens.primary),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Saldo Koperasi (RFID): Rp ${coopBalance.toStringAsFixed(0)}',
                              style: TextStyle(fontSize: 13, color: tokens.textSecondary, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      if (currentVoucher != null) ...[
                        Container(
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
                                  Text(
                                    currentVoucher['voucher_code']?.toString() ?? '-',
                                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: tokens.primary),
                                  ),
                                  Chip(
                                    label: Text(
                                      currentVoucher['is_redeemed'] == true ? 'Sudah Ditukar' : 'Aktif',
                                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                currentVoucher['reward_value']?.toString() ?? '',
                                style: TextStyle(fontWeight: FontWeight.w600, color: tokens.textPrimary),
                              ),
                              if (currentVoucher['valid_until'] != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text(
                                    'Berlaku s/d ${currentVoucher['valid_until']}',
                                    style: TextStyle(fontSize: 12, color: tokens.textMuted),
                                  ),
                                ),
                              if (currentVoucher['is_redeemed'] != true && currentVoucher['is_expired'] != true) ...[
                                const SizedBox(height: 14),
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton(
                                        onPressed: _submitting
                                            ? null
                                            : () => _handleAction(() => _api.claimVoucher(currentVoucher['id'] as int)),
                                        child: const Text('Tandai Klaim'),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: ElevatedButton(
                                        onPressed: _submitting
                                            ? null
                                            : () => _handleAction(
                                                () => _api.convertVoucherToRfid(currentVoucher['id'] as int)),
                                        child: const Text('Ke Saldo RFID'),
                                      ),
                                    ),
                                  ],
                                ),
                              ] else if (currentVoucher['is_redeemed'] == true &&
                                  (currentVoucher['converted_to_rfid'] == true ||
                                      (currentVoucher['notes']?.toString().toLowerCase().contains('rfid') ?? false))) ...[
                                const SizedBox(height: 12),
                                SizedBox(
                                  width: double.infinity,
                                  child: OutlinedButton(
                                    onPressed: _submitting
                                        ? null
                                        : () => _handleAction(
                                            () => _api.revertVoucherFromRfid(currentVoucher['id'] as int)),
                                    child: const Text('Batalkan Transfer ke Saldo RFID'),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                      ],
                      Text(
                        'Riwayat Voucher',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: tokens.textPrimary),
                      ),
                      const SizedBox(height: 8),
                      if (history.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(20),
                          child: Center(child: Text('Belum ada riwayat voucher.', style: TextStyle(color: tokens.textMuted))),
                        )
                      else
                        ...history.map((v) => Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              decoration: BoxDecoration(
                                color: tokens.bgSurface,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: tokens.borderSubtle),
                              ),
                              child: ListTile(
                                title: Text(
                                  v['voucher_code']?.toString() ?? '-',
                                  style: TextStyle(fontWeight: FontWeight.w700, color: tokens.textPrimary),
                                ),
                                subtitle: Text(
                                  '${v['period']} • ${v['reward_value']}',
                                  style: TextStyle(fontSize: 12.5, color: tokens.textSecondary),
                                ),
                                trailing: Text(
                                  v['is_redeemed'] == true ? 'Ditukar' : 'Aktif',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: v['is_redeemed'] == true ? tokens.textMuted : tokens.primary,
                                  ),
                                ),
                              ),
                            )),
                    ],
                  ),
                ),
    );
  }
}
