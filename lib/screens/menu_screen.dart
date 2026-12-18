import 'package:flutter/material.dart';
import '../models/user.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_badge.dart';
import '../widgets/app_card.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/app_skeleton.dart';
import '../widgets/app_toast.dart';
import 'admin_module_screen.dart';
import 'agenda_screen.dart';
import 'chat_screen.dart';
import 'disposisi_screen.dart';
import 'dzikir_screen.dart';
import 'employee_coop_screen.dart';
import 'employee_documents_screen.dart';
import 'form_habit_screen.dart';
import 'haid_history_screen.dart';
import 'hpt_screen.dart';
import 'kajian_screen.dart';
import 'koperasi_full_screen.dart';
import 'kpi_screen.dart';
import 'notifications_screen.dart';
import 'notulen_screen.dart';
import 'presensi_screen.dart';
import 'qibla_screen.dart';
import 'quran_recap_screen.dart';
import 'quran_sessions_screen.dart';
import 'teacher_administrations_screen.dart';
import 'teacher_journals_screen.dart';
import 'unit_management_screens.dart';
import 'vouchers_screen.dart';

class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key, this.user});

  final User? user;

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  final _api = ApiService();
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _groups = const [];
  int _unreadCount = 0;

  @override
  void initState() {
    super.initState();
    _loadMenu();
  }

  Future<void> _loadMenu() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await _api.getMenu();
      if (!mounted) return;
      if (res != null && res['success'] == true && res['data'] is Map<String, dynamic>) {
        final data = res['data'] as Map<String, dynamic>;
        final rawGroups = (data['menu_groups'] as List? ?? const [])
            .whereType<Map>()
            .map((g) => Map<String, dynamic>.from(g))
            .toList();
        setState(() {
          _groups = rawGroups;
          _unreadCount = (data['unread_count'] as num?)?.toInt() ?? 0;
          _loading = false;
        });
      } else {
        setState(() {
          _error = (res?['message'] as String?) ?? 'Gagal memuat daftar menu.';
          _loading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Terjadi kesalahan saat memuat menu: $e';
        _loading = false;
      });
    }
  }

  IconData _iconForKey(String key) => switch (key) {
        'presensiku' => Icons.fingerprint_rounded,
        'input-habit' => Icons.check_circle_outline_rounded,
        'quran-hadis' => Icons.menu_book_rounded,
        'dzikir' => Icons.wb_twilight_rounded,
        'hpt' => Icons.library_books_outlined,
        'qiblat' => Icons.explore_outlined,
        'rekap-quran' => Icons.bar_chart_rounded,
        'kajian' => Icons.auto_stories_outlined,
        'voucher-habit' => Icons.confirmation_number_outlined,
        'haid' => Icons.calendar_month_outlined,
        'jurnal-guru' => Icons.edit_note_rounded,
        'administrasi-guru' => Icons.assignment_outlined,
        'arsip-kepegawaian' => Icons.folder_shared_outlined,
        'rapor-kpi' || 'tugas-penilaian-kpi' || 'evaluasi-kpi' => Icons.insights_rounded,
        'notifikasi' => Icons.notifications_outlined,
        'buat-pengumuman' => Icons.campaign_outlined,
        'chat' => Icons.chat_bubble_outline_rounded,
        'notulen' => Icons.groups_outlined,
        'tata-usaha-dashboard' || 'surat-masuk' || 'surat-keluar' => Icons.mark_email_read_outlined,
        'disposisi' => Icons.forward_to_inbox_outlined,
        'pengaturan-surat' => Icons.settings_applications_outlined,
        'koperasi-dashboard' || 'koperasi-pos' => Icons.point_of_sale_rounded,
        'koperasi-products' || 'koperasi-stock-opname' => Icons.inventory_2_outlined,
        'koperasi-discounts' => Icons.local_offer_outlined,
        'koperasi-history' || 'koperasi-reports' => Icons.receipt_long_outlined,
        'koperasi-members' => Icons.badge_outlined,
        'koperasi-bon' => Icons.account_balance_wallet_outlined,
        'koperasi-settings' => Icons.storefront_outlined,
        'kurikulum-dashboard' || 'rekap-administrasi-guru' || 'rekap-jurnal-guru' => Icons.fact_check_outlined,
        'rekap-presensi' || 'jadwal-piket' || 'jadwal-khusus' || 'hari-libur' => Icons.schedule_outlined,
        'semua-laporan' || 'belum-isi-habit' || 'voucher-koperasi' || 'master-habit' => Icons.analytics_outlined,
        'daftar-user' || 'daftar-divisi' || 'verifikasi-arsip' => Icons.people_outline_rounded,
        _ => Icons.admin_panel_settings_outlined,
      };

  void _openMenuItem(Map<String, dynamic> item) {
    final key = (item['key'] ?? '').toString();
    final label = (item['label'] ?? key).toString();
    final isWebOnly = item['web_only'] == true;

    Widget? target = switch (key) {
      'presensiku' => const PresensiScreen(),
      'input-habit' => const FormHabitScreen(),
      'quran-hadis' => const QuranSessionsScreen(),
      'dzikir' => const DzikirScreen(),
      'hpt' => const HptScreen(),
      'qiblat' => const QiblaScreen(),
      'rekap-quran' => const QuranRecapScreen(),
      'kajian' => const KajianScreen(),
      'voucher-habit' => const VouchersScreen(),
      'haid' => const HaidHistoryScreen(),
      'jurnal-guru' => const TeacherJournalsScreen(),
      'administrasi-guru' => const TeacherAdministrationsScreen(),
      'arsip-kepegawaian' => const EmployeeDocumentsScreen(),
      'rapor-kpi' => const KpiScreen(),
      'tugas-penilaian-kpi' => const KpiScreen(initialTab: 1),
      'koperasi-belanja' => const EmployeeCoopScreen(initialTab: 0),
      'koperasi-riwayat' => const EmployeeCoopScreen(initialTab: 1),
      'notifikasi' => const NotificationsScreen(),
      'buat-pengumuman' => const NotificationsScreen(openBroadcastOnStart: true),
      'chat' => const ChatScreen(),
      'notulen' => const NotulenScreen(),
      'kalender-agenda' => const AgendaScreen(manageMode: false),
      'kelola-agenda' => const AgendaScreen(manageMode: true),
      'tata-usaha-dashboard' || 'surat-masuk' => const TataUsahaScreen(initialTab: 0),
      'surat-keluar' => const TataUsahaScreen(initialTab: 1),
      'disposisi' => const DisposisiScreen(),
      'pengaturan-surat' => AdminModuleScreen(moduleKey: key, title: label),
      'koperasi-dashboard' || 'koperasi-pos' || 'koperasi-history' || 'koperasi-reports' || 'koperasi-settings' =>
        const KoperasiFullScreen(initialTab: 0),
      'koperasi-orders' => const KoperasiFullScreen(initialTab: 1),
      'koperasi-vouchers' => const KoperasiFullScreen(initialTab: 2),
      'koperasi-products' || 'koperasi-discounts' || 'koperasi-stock-opname' =>
        const KoperasiFullScreen(initialTab: 3),
      'koperasi-bon' || 'koperasi-members' => const KoperasiFullScreen(initialTab: 4),
      'koperasi-payables' => const KoperasiFullScreen(initialTab: 5),
      'kurikulum-dashboard' || 'rekap-administrasi-guru' || 'rekap-jurnal-guru' || 'evaluasi-kpi' =>
        const ReviewAdministrasiScreen(),
      'delegasi-kpi' ||
      'persetujuan-kpi' ||
      'jadwal-piket' ||
      'jadwal-khusus' ||
      'hari-libur' ||
      'master-habit' ||
      'daftar-divisi' ||
      'settings' ||
      'settings-hr' ||
      'login-logs' ||
      'system-monitor' =>
        AdminModuleScreen(moduleKey: key, title: label),
      'rekap-presensi' ||
      'semua-laporan' ||
      'belum-isi-habit' ||
      'voucher-koperasi' ||
      'daftar-user' ||
      'verifikasi-arsip' =>
        const AdminPanelScreen(),
      _ => null,
    };

    if (target != null) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => target));
      return;
    }

    if (isWebOnly) {
      AppToast.show(context, 'Menu "$label" dibuka melalui versi Web Admin.');
      return;
    }

    AppToast.show(context, 'Menu "$label" akan dilengkapi pada modul berikutnya.');
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);

    return RefreshIndicator(
      onRefresh: _loadMenu,
      color: tokens.primary,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
        children: [
          if (_loading) ...[
            const AppSkeletonCard(lines: 3),
            const SizedBox(height: 12),
            const AppSkeletonCard(lines: 3),
          ] else if (_error != null) ...[
            AppErrorState(message: _error!, onRetry: _loadMenu),
          ] else if (_groups.isEmpty) ...[
            AppEmptyState(
              title: 'Menu Kosong',
              message: 'Tidak ada menu yang tersedia untuk akun ini.',
              actionLabel: 'Muat Ulang',
              onAction: _loadMenu,
            ),
          ] else ...[
            for (final group in _groups) ...[
              _SectionTitle(
                title: (group['label'] ?? '').toString(),
                tokens: tokens,
              ),
              const SizedBox(height: 10),
              _MenuGrid(
                tokens: tokens,
                unreadCount: _unreadCount,
                items: (group['items'] as List? ?? const [])
                    .whereType<Map>()
                    .map((raw) => Map<String, dynamic>.from(raw))
                    .toList(),
                iconForKey: _iconForKey,
                onTapItem: _openMenuItem,
              ),
              const SizedBox(height: 16),
            ],
          ],
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.tokens});

  final String title;
  final AppThemeTokens tokens;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: tokens.textSecondary,
        letterSpacing: 0.2,
      ),
    );
  }
}

class _MenuGrid extends StatelessWidget {
  const _MenuGrid({
    required this.items,
    required this.tokens,
    required this.unreadCount,
    required this.iconForKey,
    required this.onTapItem,
  });

  final List<Map<String, dynamic>> items;
  final AppThemeTokens tokens;
  final int unreadCount;
  final IconData Function(String key) iconForKey;
  final void Function(Map<String, dynamic> item) onTapItem;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 0.92,
      ),
      itemBuilder: (context, index) {
        final item = items[index];
        final key = (item['key'] ?? '').toString();
        final label = (item['label'] ?? key).toString();
        final isWebOnly = item['web_only'] == true;
        final showBadge = key == 'notifikasi' && unreadCount > 0;

        return AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          radius: 12,
          onTap: () => onTapItem(item),
          child: Stack(
            children: [
              Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: tokens.primarySoft,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(iconForKey(key), size: 18, color: tokens.primary),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      label,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: tokens.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              if (showBadge)
                Positioned(
                  top: 0,
                  right: 0,
                  child: AppBadge('$unreadCount', variant: AppBadgeVariant.danger),
                )
              else if (isWebOnly)
                Positioned(
                  top: 0,
                  right: 0,
                  child: Icon(Icons.open_in_new_rounded, size: 13, color: tokens.textMuted),
                ),
            ],
          ),
        );
      },
    );
  }
}
