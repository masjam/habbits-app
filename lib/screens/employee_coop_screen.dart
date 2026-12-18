import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_badge.dart';
import '../widgets/app_card.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/app_skeleton.dart';
import '../widgets/app_toast.dart';

class EmployeeCoopScreen extends StatefulWidget {
  const EmployeeCoopScreen({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  State<EmployeeCoopScreen> createState() => _EmployeeCoopScreenState();
}

class _EmployeeCoopScreenState extends State<EmployeeCoopScreen> with SingleTickerProviderStateMixin {
  final _api = ApiService();
  late final TabController _tabCtrl;
  bool _loading = true;
  bool _submitting = false;
  List<Map<String, dynamic>> _products = const [];
  List<Map<String, dynamic>> _orders = const [];
  final Map<int, int> _cart = {};
  double _balance = 0;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this, initialIndex: widget.initialTab);
    _load();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await Future.wait([
      _api.getJson('/pegawai/koperasi/belanja'),
      _api.getJson('/pegawai/koperasi/riwayat'),
    ]);
    if (!mounted) return;
    final shopData = res[0]?['data'];
    final histData = res[1]?['data'];
    setState(() {
      _products = ((shopData is Map ? shopData['products'] : null) as List? ?? const [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      _balance = (shopData is Map ? (shopData['balance'] ?? shopData['coop_balance'] ?? 0) : 0 as num).toDouble();
      _orders = ((histData is Map ? histData['orders'] : null) as List? ?? const [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      _loading = false;
    });
  }

  double get _cartTotal {
    double sum = 0;
    for (final p in _products) {
      final id = (p['id'] as num?)?.toInt();
      if (id == null) continue;
      final qty = _cart[id] ?? 0;
      if (qty > 0) sum += ((p['price'] ?? p['selling_price'] ?? 0) as num).toDouble() * qty;
    }
    return sum;
  }

  Future<void> _checkout() async {
    if (_cart.isEmpty) return;
    final items = _cart.entries.map((e) => {'product_id': e.key, 'quantity': e.value}).toList();
    setState(() => _submitting = true);
    final res = await _api.postJson('/pegawai/koperasi/orders', {'items': items});
    if (!mounted) return;
    setState(() => _submitting = false);
    AppToast.show(context, res['message']?.toString() ?? 'Pesanan diproses', isError: res['success'] != true);
    if (res['success'] == true) {
      _cart.clear();
      _load();
    }
  }

  Future<void> _openPinDialog() async {
    final pinCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Atur PIN Saldo Koperasi'),
        content: TextField(
          controller: pinCtrl,
          keyboardType: TextInputType.number,
          obscureText: true,
          maxLength: 6,
          decoration: const InputDecoration(labelText: 'PIN Baru (6 digit)'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Simpan')),
        ],
      ),
    );
    if (ok == true && pinCtrl.text.trim().isNotEmpty) {
      final res = await _api.postJson('/pegawai/koperasi/pin', {'pin': pinCtrl.text.trim()});
      if (mounted) {
        AppToast.show(context, res['message']?.toString() ?? 'PIN diperbarui', isError: res['success'] != true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);
    return Scaffold(
      backgroundColor: tokens.bgBase,
      appBar: AppBar(
        title: const Text('Koperasi Pegawai'),
        actions: [
          IconButton(icon: const Icon(Icons.pin_outlined), tooltip: 'Atur PIN Saldo', onPressed: _openPinDialog),
        ],
        bottom: TabBar(
          controller: _tabCtrl,
          tabs: const [Tab(text: 'Belanja'), Tab(text: 'Riwayat Pesanan')],
        ),
      ),
      body: TabBarView(
        controller: _tabCtrl,
        children: [
          RefreshIndicator(
            onRefresh: _load,
            color: tokens.primary,
            child: ListView(
              padding: const EdgeInsets.all(14),
              children: [
                AppCard(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Saldo Koperasi', style: TextStyle(color: tokens.textSecondary, fontWeight: FontWeight.w600)),
                      Text('Rp ${_balance.toStringAsFixed(0)}',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: tokens.primary)),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                if (_loading) ...[
                  const AppSkeletonCard(lines: 3),
                ] else if (_products.isEmpty) ...[
                  AppEmptyState(title: 'Katalog Kosong', message: 'Belum ada produk tersedia.', onAction: _load),
                ] else ...[
                  for (final p in _products) ...[
                    Builder(builder: (context) {
                      final id = (p['id'] as num?)?.toInt() ?? 0;
                      final qty = _cart[id] ?? 0;
                      final price = ((p['price'] ?? p['selling_price'] ?? 0) as num).toDouble();
                      return AppCard(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text((p['name'] ?? '-').toString(),
                                      style: TextStyle(fontWeight: FontWeight.w700, color: tokens.textPrimary)),
                                  Text('Rp ${price.toStringAsFixed(0)} • Stok: ${p['stock'] ?? 0}',
                                      style: TextStyle(fontSize: 12, color: tokens.textMuted)),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.remove_circle_outline),
                              onPressed: qty > 0
                                  ? () => setState(() {
                                        if (qty <= 1) {
                                          _cart.remove(id);
                                        } else {
                                          _cart[id] = qty - 1;
                                        }
                                      })
                                  : null,
                            ),
                            Text('$qty', style: const TextStyle(fontWeight: FontWeight.w700)),
                            IconButton(
                              icon: Icon(Icons.add_circle_outline, color: tokens.primary),
                              onPressed: () => setState(() => _cart[id] = qty + 1),
                            ),
                          ],
                        ),
                      );
                    }),
                    const SizedBox(height: 8),
                  ],
                ],
              ],
            ),
          ),
          RefreshIndicator(
            onRefresh: _load,
            color: tokens.primary,
            child: ListView(
              padding: const EdgeInsets.all(14),
              children: [
                if (_loading)
                  const AppSkeletonCard(lines: 3)
                else if (_orders.isEmpty)
                  AppEmptyState(title: 'Belum Ada Pesanan', message: 'Riwayat pesanan Anda kosong.', onAction: _load)
                else
                  for (final o in _orders) ...[
                    AppCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(o['order_number']?.toString() ?? '#${o['id']}',
                                  style: TextStyle(fontWeight: FontWeight.w700, color: tokens.textPrimary)),
                              AppBadge((o['status'] ?? '-').toString(), variant: AppBadgeVariant.primary),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text('Total: Rp ${o['total_amount'] ?? 0}',
                              style: TextStyle(color: tokens.textSecondary, fontSize: 13)),
                          if (o['status'] == 'pending') ...[
                            const SizedBox(height: 8),
                            OutlinedButton(
                              onPressed: _submitting
                                  ? null
                                  : () async {
                                      final res = await _api.postJson('/pegawai/koperasi/orders/${o['id']}/cancel');
                                      if (!context.mounted) return;
                                      AppToast.show(context, res['message']?.toString() ?? 'Dibatalkan',
                                          isError: res['success'] != true);
                                      if (res['success'] == true) _load();
                                    },
                              child: const Text('Batalkan Pesanan'),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: _cart.isEmpty
          ? null
          : SafeArea(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: tokens.bgSurface,
                  border: Border(top: BorderSide(color: tokens.borderSubtle)),
                ),
                child: FilledButton(
                  onPressed: _submitting ? null : _checkout,
                  child: Text('Pesan Sekarang (Rp ${_cartTotal.toStringAsFixed(0)})'),
                ),
              ),
            ),
    );
  }
}
