import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_badge.dart';
import '../widgets/app_card.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/app_skeleton.dart';
import '../widgets/app_toast.dart';

class TataUsahaScreen extends StatefulWidget {
  const TataUsahaScreen({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  State<TataUsahaScreen> createState() => _TataUsahaScreenState();
}

class _TataUsahaScreenState extends State<TataUsahaScreen> {
  final _api = ApiService();
  bool _loading = true;
  List<dynamic> _suratMasuk = [];
  List<dynamic> _suratKeluar = [];
  List<dynamic> _disposisi = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await Future.wait([
      _api.getTuSuratMasuk(),
      _api.getTuSuratKeluar(),
      _api.getTuDisposisi(),
    ]);
    if (!mounted) return;
    setState(() {
      _suratMasuk = (res[0]?['data']?['suratMasuk']?['data'] as List?) ?? [];
      _suratKeluar = (res[1]?['data']?['suratKeluar']?['data'] as List?) ?? [];
      _disposisi = (res[2]?['data']?['disposisi']?['data'] as List?) ?? [];
      _loading = false;
    });
  }

  Future<void> _approveSuratKeluar(int id) async {
    final res = await _api.approveTuSuratKeluar(id);
    if (!mounted) return;
    final ok = res['success'] == true;
    AppToast.show(context, (res['message'] ?? '').toString(), isSuccess: ok, isError: !ok);
    if (ok) _load();
  }

  Future<void> _deleteSurat(bool isMasuk, int id) async {
    final res = isMasuk ? await _api.deleteTuSuratMasuk(id) : await _api.deleteTuSuratKeluar(id);
    if (!mounted) return;
    final ok = res['success'] == true;
    AppToast.show(context, (res['message'] ?? '').toString(), isSuccess: ok, isError: !ok);
    if (ok) _load();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);
    return DefaultTabController(
      length: 3,
      initialIndex: widget.initialTab,
      child: Scaffold(
        backgroundColor: tokens.bgBase,
        appBar: AppBar(
          title: const Text('Tata Usaha'),
          bottom: TabBar(
            labelColor: tokens.primary,
            unselectedLabelColor: tokens.textSecondary,
            indicatorColor: tokens.primary,
            tabs: [
              Tab(text: 'Masuk (${_suratMasuk.length})'),
              Tab(text: 'Keluar (${_suratKeluar.length})'),
              Tab(text: 'Disposisi (${_disposisi.length})'),
            ],
          ),
        ),
        body: _loading
            ? ListView(
                padding: const EdgeInsets.all(14),
                children: const [AppSkeletonCard(lines: 3), SizedBox(height: 10), AppSkeletonCard(lines: 3)],
              )
            : TabBarView(
                children: [
                  _buildSuratList(tokens, _suratMasuk, isMasuk: true),
                  _buildSuratList(tokens, _suratKeluar, isMasuk: false),
                  _SimpleList(items: _disposisi, titleKey: 'instruksi', subKey: 'status', onRefresh: _load),
                ],
              ),
      ),
    );
  }

  Widget _buildSuratList(AppThemeTokens tokens, List<dynamic> items, {required bool isMasuk}) {
    if (items.isEmpty) {
      return AppEmptyState(
        title: isMasuk ? 'Belum Ada Surat Masuk' : 'Belum Ada Surat Keluar',
        icon: Icons.mark_email_read_outlined,
        actionLabel: 'Muat Ulang',
        onAction: _load,
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      color: tokens.primary,
      child: ListView.separated(
        padding: const EdgeInsets.all(14),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (_, index) {
          final item = items[index] as Map<String, dynamic>;
          final id = (item['id'] as num?)?.toInt();
          final status = (item['status'] ?? '').toString();
          return AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item['perihal']?.toString() ?? '-',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: tokens.textPrimary),
                      ),
                    ),
                    if (status.isNotEmpty)
                      AppBadge(
                        status,
                        variant: status == 'approved' || status == 'disetujui'
                            ? AppBadgeVariant.success
                            : AppBadgeVariant.warning,
                      ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  '${item['nomor_surat'] ?? '-'} • ${item['tanggal_surat'] ?? item['created_at'] ?? ''}',
                  style: TextStyle(fontSize: 11.5, color: tokens.textSecondary),
                ),
                if (id != null) ...[
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (!isMasuk && status != 'approved' && status != 'disetujui')
                        TextButton.icon(
                          onPressed: () => _approveSuratKeluar(id),
                          icon: const Icon(Icons.check_circle_outline, size: 16),
                          label: const Text('Setujui', style: TextStyle(fontSize: 12)),
                        ),
                      TextButton.icon(
                        onPressed: () => _deleteSurat(isMasuk, id),
                        style: TextButton.styleFrom(foregroundColor: tokens.danger),
                        icon: const Icon(Icons.delete_outline, size: 16),
                        label: const Text('Hapus', style: TextStyle(fontSize: 12)),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class KoperasiScreen extends StatefulWidget {
  const KoperasiScreen({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  State<KoperasiScreen> createState() => _KoperasiScreenState();
}

class _KoperasiScreenState extends State<KoperasiScreen> {
  final _api = ApiService();
  bool _loading = true;
  Map<String, dynamic>? _posData;
  List<dynamic> _bonList = [];
  List<dynamic> _products = [];
  List<dynamic> _members = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await Future.wait([
      _api.getKoperasiPos(),
      _api.getKoperasiBon(),
      _api.getKoperasiProducts(),
      _api.getKoperasiMembers(),
    ]);
    if (!mounted) return;
    setState(() {
      _posData = res[0]?['data'] as Map<String, dynamic>?;
      _bonList = (res[1]?['data']?['transactions']?['data'] as List?) ?? [];
      final prodData = res[2]?['data'];
      _products = prodData is Map ? ((prodData['products']?['data'] as List?) ?? (prodData['products'] as List?) ?? []) : [];
      final memData = res[3]?['data'];
      _members = memData is Map ? ((memData['members']?['data'] as List?) ?? (memData['members'] as List?) ?? []) : [];
      _loading = false;
    });
  }

  Future<void> _showRedeemDialog() async {
    final codeCtrl = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Redeem Voucher Habit'),
        content: TextField(
          controller: codeCtrl,
          decoration: const InputDecoration(labelText: 'Kode Voucher'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () async {
              final code = codeCtrl.text.trim();
              if (code.isEmpty) return;
              Navigator.pop(ctx);
              final res = await _api.redeemKoperasiVoucher(code);
              if (!mounted) return;
              final ok = res['success'] == true;
              AppToast.show(context, (res['message'] ?? '').toString(), isSuccess: ok, isError: !ok);
              if (ok) _load();
            },
            child: const Text('Tukar'),
          ),
        ],
      ),
    );
  }

  Future<void> _payBon(int id) async {
    final res = await _api.payKoperasiBon(id);
    if (!mounted) return;
    final ok = res['success'] == true;
    AppToast.show(context, (res['message'] ?? '').toString(), isSuccess: ok, isError: !ok);
    if (ok) _load();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);
    final stats = (_posData?['todayStats'] as Map<String, dynamic>?) ?? {};
    final recent = (_posData?['recentTransactions'] as List?) ?? [];

    return DefaultTabController(
      length: 4,
      initialIndex: widget.initialTab,
      child: Scaffold(
        backgroundColor: tokens.bgBase,
        appBar: AppBar(
          title: const Text('Koperasi Rabbani'),
          bottom: TabBar(
            isScrollable: true,
            labelColor: tokens.primary,
            unselectedLabelColor: tokens.textSecondary,
            indicatorColor: tokens.primary,
            tabs: [
              const Tab(text: 'POS'),
              Tab(text: 'BON (${_bonList.length})'),
              Tab(text: 'Barang (${_products.length})'),
              Tab(text: 'Member (${_members.length})'),
            ],
          ),
        ),
        body: _loading
            ? ListView(
                padding: const EdgeInsets.all(14),
                children: const [AppSkeletonCard(lines: 3), SizedBox(height: 10), AppSkeletonCard(lines: 3)],
              )
            : TabBarView(
                children: [
                  RefreshIndicator(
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
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(_posData?['storeInfo']?['name']?.toString() ?? 'Koperasi',
                                      style: TextStyle(fontWeight: FontWeight.w700, color: tokens.primary)),
                                  FilledButton.icon(
                                    onPressed: _showRedeemDialog,
                                    style: FilledButton.styleFrom(
                                      backgroundColor: tokens.primary,
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                      minimumSize: Size.zero,
                                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    icon: const Icon(Icons.qr_code_scanner_rounded, size: 15),
                                    label: const Text('Redeem Voucher', style: TextStyle(fontSize: 11.5)),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Transaksi Hari Ini: ${stats['sales_count'] ?? 0} • Omzet: Rp ${stats['total_gross'] ?? 0}',
                                style: TextStyle(color: tokens.textPrimary, fontWeight: FontWeight.w600, fontSize: 12.5),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        for (final t in recent) ...[
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: AppCard(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(t['transaction_code']?.toString() ?? '-',
                                            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: tokens.textPrimary)),
                                        Text('${t['customer_name']} • ${t['payment_method']}',
                                            style: TextStyle(fontSize: 11.5, color: tokens.textSecondary)),
                                      ],
                                    ),
                                  ),
                                  AppBadge('Rp ${t['total_amount']}', variant: AppBadgeVariant.primary),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  _bonList.isEmpty
                      ? const AppEmptyState(title: 'Tidak Ada BON', icon: Icons.account_balance_wallet_outlined)
                      : RefreshIndicator(
                          onRefresh: _load,
                          color: tokens.primary,
                          child: ListView.separated(
                            padding: const EdgeInsets.all(14),
                            itemCount: _bonList.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 8),
                            itemBuilder: (_, i) {
                              final b = _bonList[i] as Map<String, dynamic>;
                              final id = (b['id'] as num?)?.toInt();
                              return AppCard(
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(b['customer_name']?.toString() ?? '-',
                                              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: tokens.textPrimary)),
                                          Text('${b['transaction_code'] ?? '-'} • Rp ${b['total_amount'] ?? 0}',
                                              style: TextStyle(fontSize: 11.5, color: tokens.textSecondary)),
                                        ],
                                      ),
                                    ),
                                    if (id != null)
                                      OutlinedButton(
                                        onPressed: () => _payBon(id),
                                        child: const Text('Lunasi', style: TextStyle(fontSize: 12)),
                                      ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                  _SimpleList(items: _products, titleKey: 'name', subKey: 'price', onRefresh: _load),
                  _SimpleList(items: _members, titleKey: 'name', subKey: 'phone', onRefresh: _load),
                ],
              ),
      ),
    );
  }
}

class ReviewAdministrasiScreen extends StatefulWidget {
  const ReviewAdministrasiScreen({super.key});

  @override
  State<ReviewAdministrasiScreen> createState() => _ReviewAdministrasiScreenState();
}

class _ReviewAdministrasiScreenState extends State<ReviewAdministrasiScreen> {
  final _api = ApiService();
  bool _loading = true;
  List<dynamic> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await _api.getAdminTeacherAdministrations();
    if (!mounted) return;
    setState(() {
      _items = (res?['data']?['documents']?['data'] as List?) ?? [];
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);
    return Scaffold(
      backgroundColor: tokens.bgBase,
      appBar: AppBar(title: const Text('Review Administrasi Guru')),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: tokens.primary))
          : _SimpleList(items: _items, titleKey: 'title', subKey: 'status', onRefresh: _load),
    );
  }
}

class AdminPanelScreen extends StatefulWidget {
  const AdminPanelScreen({super.key});

  @override
  State<AdminPanelScreen> createState() => _AdminPanelScreenState();
}

class _AdminPanelScreenState extends State<AdminPanelScreen> {
  final _api = ApiService();
  bool _loading = true;
  List<dynamic> _users = [];
  List<dynamic> _presensi = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await Future.wait([_api.getAdminUsers(), _api.getAdminPresensi()]);
    if (!mounted) return;
    setState(() {
      _users = (res[0]?['data']?['users']?['data'] as List?) ?? [];
      _presensi = (res[1]?['data']?['attendances']?['data'] as List?) ?? [];
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: tokens.bgBase,
        appBar: AppBar(
          title: const Text('Panel Admin'),
          bottom: TabBar(
            labelColor: tokens.primary,
            indicatorColor: tokens.primary,
            tabs: const [
              Tab(text: 'Pegawai'),
              Tab(text: 'Rekap Presensi'),
            ],
          ),
        ),
        body: _loading
            ? Center(child: CircularProgressIndicator(color: tokens.primary))
            : TabBarView(
                children: [
                  _SimpleList(items: _users, titleKey: 'name', subKey: 'email', onRefresh: _load),
                  _SimpleList(items: _presensi, titleKey: 'date', subKey: 'status', onRefresh: _load),
                ],
              ),
      ),
    );
  }
}

class _SimpleList extends StatelessWidget {
  const _SimpleList({
    required this.items,
    required this.titleKey,
    required this.subKey,
    required this.onRefresh,
  });

  final List<dynamic> items;
  final String titleKey;
  final String subKey;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);
    if (items.isEmpty) {
      return Center(child: Text('Belum ada data.', style: TextStyle(color: tokens.textMuted)));
    }
    return RefreshIndicator(
      onRefresh: onRefresh,
      color: tokens.primary,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: items.length,
        itemBuilder: (context, index) {
          final item = items[index] as Map<String, dynamic>;
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: tokens.bgSurface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: tokens.borderSubtle),
            ),
            child: ListTile(
              title: Text(item[titleKey]?.toString() ?? '-',
                  style: TextStyle(fontWeight: FontWeight.w700, color: tokens.textPrimary)),
              subtitle: Text(item[subKey]?.toString() ?? '-', style: TextStyle(color: tokens.textSecondary)),
            ),
          );
        },
      ),
    );
  }
}
