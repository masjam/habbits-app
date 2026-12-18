import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_badge.dart';
import '../widgets/app_card.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/app_skeleton.dart';
import '../widgets/app_toast.dart';

class KoperasiFullScreen extends StatefulWidget {
  const KoperasiFullScreen({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  State<KoperasiFullScreen> createState() => _KoperasiFullScreenState();
}

class _KoperasiFullScreenState extends State<KoperasiFullScreen> with SingleTickerProviderStateMixin {
  final _api = ApiService();
  late final TabController _tabCtrl;
  bool _loading = true;
  bool _saving = false;

  List<Map<String, dynamic>> _orders = const [];
  List<Map<String, dynamic>> _vouchers = const [];
  List<Map<String, dynamic>> _products = const [];
  List<Map<String, dynamic>> _bonList = const [];
  List<Map<String, dynamic>> _payables = const [];
  List<Map<String, dynamic>> _members = const [];

  final Map<int, int> _posCart = {};
  final _voucherCtrl = TextEditingController();
  String _paymentMethod = 'cash';

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 6, vsync: this, initialIndex: widget.initialTab.clamp(0, 5));
    _loadAll();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _voucherCtrl.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> _extractList(dynamic data, [String? key]) {
    if (data is List) return data.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    if (data is Map) {
      final raw = (key != null ? data[key] : null) ?? data['data'] ?? data['items'] ?? const [];
      if (raw is List) return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    }
    return const [];
  }

  Future<void> _loadAll() async {
    setState(() => _loading = true);
    final res = await Future.wait([
      _api.getJson('/koperasi/orders'),
      _api.getJson('/koperasi/vouchers'),
      _api.getJson('/koperasi/products'),
      _api.getJson('/koperasi/bon'),
      _api.getJson('/koperasi/payables'),
      _api.getJson('/koperasi/members'),
    ]);
    if (!mounted) return;
    setState(() {
      _orders = _extractList(res[0]?['data'], 'orders');
      _vouchers = _extractList(res[1]?['data'], 'vouchers');
      _products = _extractList(res[2]?['data'], 'products');
      _bonList = _extractList(res[3]?['data'], 'transactions');
      _payables = _extractList(res[4]?['data'], 'payables');
      _members = _extractList(res[5]?['data'], 'members');
      _loading = false;
    });
  }

  Future<void> _runAction(Future<Map<String, dynamic>> Function() fn) async {
    setState(() => _saving = true);
    final res = await fn();
    if (!mounted) return;
    setState(() => _saving = false);
    AppToast.show(context, res['message']?.toString() ?? 'Operasi selesai', isError: res['success'] != true);
    if (res['success'] == true) _loadAll();
  }

  Future<void> _checkoutPos() async {
    if (_posCart.isEmpty) {
      AppToast.show(context, 'Keranjang POS masih kosong.', isError: true);
      return;
    }
    final items = _posCart.entries.map((e) => {'product_id': e.key, 'quantity': e.value}).toList();
    await _runAction(() async {
      final res = await _api.postJson('/koperasi/pos/checkout', {
        'items': items,
        'payment_method': _paymentMethod,
        if (_voucherCtrl.text.trim().isNotEmpty) 'voucher_code': _voucherCtrl.text.trim(),
      });
      if (res['success'] == true) {
        _posCart.clear();
        _voucherCtrl.clear();
      }
      return res;
    });
  }

  Future<void> _openAddPayableDialog() async {
    final supCtrl = TextEditingController();
    final amtCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Catat Hutang Supplier'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: supCtrl, decoration: const InputDecoration(labelText: 'Nama Supplier')),
            const SizedBox(height: 8),
            TextField(
                controller: amtCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Nominal (Rp)')),
            const SizedBox(height: 8),
            TextField(controller: noteCtrl, decoration: const InputDecoration(labelText: 'Catatan')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Simpan')),
        ],
      ),
    );
    if (ok == true && supCtrl.text.trim().isNotEmpty) {
      await _runAction(() => _api.postJson('/koperasi/payables', {
            'supplier_name': supCtrl.text.trim(),
            'amount': double.tryParse(amtCtrl.text.trim()) ?? 0,
            'notes': noteCtrl.text.trim(),
          }));
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);
    return Scaffold(
      backgroundColor: tokens.bgBase,
      appBar: AppBar(
        title: const Text('Koperasi Rabbani'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _loadAll),
        ],
        bottom: TabBar(
          controller: _tabCtrl,
          isScrollable: true,
          tabs: const [
            Tab(text: 'Kasir POS'),
            Tab(text: 'Pesanan'),
            Tab(text: 'Voucher'),
            Tab(text: 'Produk'),
            Tab(text: 'BON & Member'),
            Tab(text: 'Hutang Supplier'),
          ],
        ),
      ),
      body: _loading
          ? const Padding(padding: EdgeInsets.all(14), child: AppSkeletonCard(lines: 4))
          : TabBarView(
              controller: _tabCtrl,
              children: [
                // 1. Kasir POS
                ListView(
                  padding: const EdgeInsets.all(14),
                  children: [
                    AppCard(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        children: [
                          TextField(
                            controller: _voucherCtrl,
                            decoration: const InputDecoration(labelText: 'Kode Voucher (opsional)'),
                          ),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String>(
                            value: _paymentMethod,
                            decoration: const InputDecoration(labelText: 'Metode Pembayaran'),
                            items: const [
                              DropdownMenuItem(value: 'cash', child: Text('Tunai')),
                              DropdownMenuItem(value: 'qris', child: Text('QRIS')),
                              DropdownMenuItem(value: 'balance', child: Text('Saldo RFID')),
                              DropdownMenuItem(value: 'bon', child: Text('BON / Piutang')),
                            ],
                            onChanged: (v) => setState(() => _paymentMethod = v ?? 'cash'),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton(
                              onPressed: _saving ? null : _checkoutPos,
                              child: Text('Proses Checkout (${_posCart.length} item)'),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    for (final p in _products) ...[
                      Builder(builder: (_) {
                        final id = (p['id'] as num?)?.toInt() ?? 0;
                        final qty = _posCart[id] ?? 0;
                        return AppCard(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text('${p['name']} (Rp ${p['selling_price'] ?? p['price'] ?? 0})',
                                    style: TextStyle(fontWeight: FontWeight.w600, color: tokens.textPrimary)),
                              ),
                              IconButton(
                                icon: const Icon(Icons.remove_circle_outline),
                                onPressed: qty > 0
                                    ? () => setState(() => qty <= 1 ? _posCart.remove(id) : _posCart[id] = qty - 1)
                                    : null,
                              ),
                              Text('$qty'),
                              IconButton(
                                icon: Icon(Icons.add_circle_outline, color: tokens.primary),
                                onPressed: () => setState(() => _posCart[id] = qty + 1),
                              ),
                            ],
                          ),
                        );
                      }),
                      const SizedBox(height: 6),
                    ],
                  ],
                ),
                // 2. Pesanan Masuk
                ListView(
                  padding: const EdgeInsets.all(14),
                  children: _orders.isEmpty
                      ? [AppEmptyState(title: 'Tidak Ada Pesanan', message: 'Belum ada pesanan masuk.', onAction: _loadAll)]
                      : _orders
                          .map((o) => Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: AppCard(
                                  padding: const EdgeInsets.all(12),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(o['order_number']?.toString() ?? '#${o['id']}',
                                              style: const TextStyle(fontWeight: FontWeight.w700)),
                                          AppBadge((o['status'] ?? '-').toString(), variant: AppBadgeVariant.primary),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Wrap(
                                        spacing: 8,
                                        children: [
                                          OutlinedButton(
                                            onPressed: _saving
                                                ? null
                                                : () => _runAction(() => _api.patchJson(
                                                    '/koperasi/orders/${o['id']}/status', {'status': 'completed'})),
                                            child: const Text('Selesaikan'),
                                          ),
                                          TextButton(
                                            onPressed: _saving
                                                ? null
                                                : () => _runAction(() => _api.patchJson(
                                                    '/koperasi/orders/${o['id']}/status', {'status': 'cancelled'})),
                                            child: Text('Batalkan', style: TextStyle(color: tokens.danger)),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ))
                          .toList(),
                ),
                // 3. Voucher
                ListView(
                  padding: const EdgeInsets.all(14),
                  children: _vouchers.isEmpty
                      ? [AppEmptyState(title: 'Belum Ada Voucher', message: 'Daftar voucher kosong.', onAction: _loadAll)]
                      : _vouchers
                          .map((v) => Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: AppCard(
                                  padding: const EdgeInsets.all(12),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text('${v['voucher_code'] ?? '-'} • ${v['user']?['name'] ?? ''}'),
                                      AppBadge(
                                        v['is_redeemed'] == true ? 'Ditukar' : 'Aktif',
                                        variant: v['is_redeemed'] == true
                                            ? AppBadgeVariant.neutral
                                            : AppBadgeVariant.success,
                                      ),
                                    ],
                                  ),
                                ),
                              ))
                          .toList(),
                ),
                // 4. Produk
                ListView(
                  padding: const EdgeInsets.all(14),
                  children: _products
                      .map((p) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: AppCard(
                              padding: const EdgeInsets.all(12),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(child: Text('${p['name'] ?? '-'} (Stok: ${p['stock'] ?? 0})')),
                                  Text('Rp ${p['selling_price'] ?? p['price'] ?? 0}',
                                      style: TextStyle(fontWeight: FontWeight.w700, color: tokens.primary)),
                                ],
                              ),
                            ),
                          ))
                      .toList(),
                ),
                // 5. BON & Member
                ListView(
                  padding: const EdgeInsets.all(14),
                  children: [
                    Text('BON Aktif (${_bonList.length})',
                        style: TextStyle(fontWeight: FontWeight.w700, color: tokens.textPrimary)),
                    const SizedBox(height: 8),
                    for (final b in _bonList) ...[
                      AppCard(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(child: Text('${b['customer_name'] ?? b['user']?['name'] ?? '-'} • Rp ${b['total_amount'] ?? 0}')),
                            OutlinedButton(
                              onPressed: _saving
                                  ? null
                                  : () => _runAction(() => _api.postJson('/koperasi/bon/${b['id']}/pay')),
                              child: const Text('Lunasi'),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    const SizedBox(height: 12),
                    Text('Member Terdaftar (${_members.length})',
                        style: TextStyle(fontWeight: FontWeight.w700, color: tokens.textPrimary)),
                    const SizedBox(height: 8),
                    for (final m in _members) ...[
                      AppCard(
                        padding: const EdgeInsets.all(12),
                        child: Text('${m['name'] ?? '-'} • Saldo: Rp ${m['balance'] ?? 0}'),
                      ),
                      const SizedBox(height: 6),
                    ],
                  ],
                ),
                // 6. Hutang Supplier (Payables)
                ListView(
                  padding: const EdgeInsets.all(14),
                  children: [
                    FilledButton.icon(
                      onPressed: _saving ? null : _openAddPayableDialog,
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Tambah Hutang Supplier'),
                    ),
                    const SizedBox(height: 10),
                    if (_payables.isEmpty)
                      AppEmptyState(title: 'Tidak Ada Hutang', message: 'Semua hutang supplier lunas.', onAction: _loadAll)
                    else
                      for (final p in _payables) ...[
                        AppCard(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text((p['supplier_name'] ?? '-').toString(),
                                        style: const TextStyle(fontWeight: FontWeight.w700)),
                                    Text('Sisa: Rp ${p['remaining_amount'] ?? p['amount'] ?? 0}',
                                        style: TextStyle(fontSize: 12.5, color: tokens.textSecondary)),
                                  ],
                                ),
                              ),
                              if (p['status'] != 'paid')
                                OutlinedButton(
                                  onPressed: _saving
                                      ? null
                                      : () => _runAction(() => _api.postJson('/koperasi/payables/${p['id']}/pay', {
                                            'amount': p['remaining_amount'] ?? p['amount'] ?? 0,
                                          })),
                                  child: const Text('Bayar'),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                  ],
                ),
              ],
            ),
    );
  }
}
