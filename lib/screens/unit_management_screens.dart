import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

class TataUsahaScreen extends StatefulWidget {
  const TataUsahaScreen({super.key});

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

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: tokens.bgBase,
        appBar: AppBar(
          title: const Text('Tata Usaha'),
          bottom: TabBar(
            labelColor: tokens.primary,
            indicatorColor: tokens.primary,
            tabs: const [
              Tab(text: 'Surat Masuk'),
              Tab(text: 'Surat Keluar'),
              Tab(text: 'Disposisi'),
            ],
          ),
        ),
        body: _loading
            ? Center(child: CircularProgressIndicator(color: tokens.primary))
            : TabBarView(
                children: [
                  _SimpleList(items: _suratMasuk, titleKey: 'perihal', subKey: 'nomor_surat', onRefresh: _load),
                  _SimpleList(items: _suratKeluar, titleKey: 'perihal', subKey: 'nomor_surat', onRefresh: _load),
                  _SimpleList(items: _disposisi, titleKey: 'instruksi', subKey: 'status', onRefresh: _load),
                ],
              ),
      ),
    );
  }
}

class KoperasiScreen extends StatefulWidget {
  const KoperasiScreen({super.key});

  @override
  State<KoperasiScreen> createState() => _KoperasiScreenState();
}

class _KoperasiScreenState extends State<KoperasiScreen> {
  final _api = ApiService();
  bool _loading = true;
  Map<String, dynamic>? _posData;
  List<dynamic> _bonList = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await Future.wait([_api.getKoperasiPos(), _api.getKoperasiBon()]);
    if (!mounted) return;
    setState(() {
      _posData = res[0]?['data'] as Map<String, dynamic>?;
      _bonList = (res[1]?['data']?['transactions']?['data'] as List?) ?? [];
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);
    final stats = (_posData?['todayStats'] as Map<String, dynamic>?) ?? {};
    final recent = (_posData?['recentTransactions'] as List?) ?? [];

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: tokens.bgBase,
        appBar: AppBar(
          title: const Text('Koperasi POS'),
          bottom: TabBar(
            labelColor: tokens.primary,
            indicatorColor: tokens.primary,
            tabs: const [
              Tab(text: 'Ringkasan POS'),
              Tab(text: 'Daftar BON'),
            ],
          ),
        ),
        body: _loading
            ? Center(child: CircularProgressIndicator(color: tokens.primary))
            : TabBarView(
                children: [
                  RefreshIndicator(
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
                              Text(_posData?['storeInfo']?['name']?.toString() ?? 'Koperasi',
                                  style: TextStyle(fontWeight: FontWeight.w700, color: tokens.primary)),
                              const SizedBox(height: 6),
                              Text(
                                'Transaksi Hari Ini: ${stats['sales_count'] ?? 0} • Omzet: Rp ${stats['total_gross'] ?? 0}',
                                style: TextStyle(color: tokens.textPrimary, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        ...recent.map((t) => Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              decoration: BoxDecoration(
                                color: tokens.bgSurface,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: tokens.borderSubtle),
                              ),
                              child: ListTile(
                                title: Text(t['transaction_code']?.toString() ?? '-',
                                    style: TextStyle(fontWeight: FontWeight.w700, color: tokens.textPrimary)),
                                subtitle: Text('${t['customer_name']} • ${t['payment_method']}',
                                    style: TextStyle(color: tokens.textSecondary)),
                                trailing: Text('Rp ${t['total_amount']}',
                                    style: TextStyle(fontWeight: FontWeight.w700, color: tokens.primary)),
                              ),
                            )),
                      ],
                    ),
                  ),
                  _SimpleList(items: _bonList, titleKey: 'customer_name', subKey: 'transaction_code', onRefresh: _load),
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
