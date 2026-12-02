import 'package:flutter/material.dart';
import '../main.dart';
import '../models/user.dart';
import '../theme/app_theme.dart';
import 'chat_screen.dart';
import 'disposisi_screen.dart';
import 'employee_documents_screen.dart';
import 'kajian_screen.dart';
import 'kpi_screen.dart';
import 'notifications_screen.dart';
import 'notulen_screen.dart';
import 'presensi_screen.dart';
import 'quran_recap_screen.dart';
import 'quran_sessions_screen.dart';
import 'teacher_administrations_screen.dart';
import 'teacher_journals_screen.dart';
import 'unit_management_screens.dart';
import 'vouchers_screen.dart';

class MenuScreen extends StatelessWidget {
  const MenuScreen({super.key, this.user});

  final User? user;

  void _showComingSoon(BuildContext context, String title) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Fitur "$title" disiapkan pada tahap berikutnya (API sudah aktif).'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);
    final roles = user?.roles ?? const <String>[];
    final isAdmin = roles.any((r) => r == 'admin' || r == 'superadmin');
    final isKepsek = roles.contains('kepala_sekolah') || isAdmin;
    final isKurikulum = roles.contains('kurikulum') || isKepsek;
    final isTu = roles.contains('tata_usaha') || roles.contains('kepala_sekolah') || roles.contains('superadmin');
    final isKoperasi = roles.contains('koperasi') || roles.contains('superadmin');

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        _SectionTitle(title: 'Ibadah & Personal', tokens: tokens),
        const SizedBox(height: 10),
        _MenuGrid(
          tokens: tokens,
          items: [
            _MenuEntry('Presensi', Icons.fingerprint_rounded,
                () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PresensiScreen()))),
            _MenuEntry('Voucher Habit', Icons.confirmation_number_outlined,
                () => Navigator.push(context, MaterialPageRoute(builder: (_) => const VouchersScreen()))),
            _MenuEntry('Al-Qur\'an', Icons.menu_book_rounded,
                () => Navigator.push(context, MaterialPageRoute(builder: (_) => const QuranSessionsScreen()))),
            _MenuEntry('Rekap Qur\'an', Icons.bar_chart_rounded,
                () => Navigator.push(context, MaterialPageRoute(builder: (_) => const QuranRecapScreen()))),
            _MenuEntry('Kajian', Icons.auto_stories_outlined,
                () => Navigator.push(context, MaterialPageRoute(builder: (_) => const KajianScreen()))),
            _MenuEntry('Notifikasi', Icons.notifications_outlined,
                () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsScreen()))),
          ],
        ),
        const SizedBox(height: 20),
        _SectionTitle(title: 'Korporat & Sekolah', tokens: tokens),
        const SizedBox(height: 10),
        _MenuGrid(
          tokens: tokens,
          items: [
            _MenuEntry('Jurnal Guru', Icons.edit_note_rounded,
                () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TeacherJournalsScreen()))),
            _MenuEntry('E-Filing', Icons.folder_shared_outlined,
                () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EmployeeDocumentsScreen()))),
            _MenuEntry('Adm. Guru', Icons.assignment_outlined,
                () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TeacherAdministrationsScreen()))),
            _MenuEntry('KPI Saya', Icons.insights_rounded,
                () => Navigator.push(context, MaterialPageRoute(builder: (_) => const KpiScreen()))),
            _MenuEntry('Notulen', Icons.groups_outlined,
                () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotulenScreen()))),
            _MenuEntry('Chat Pegawai', Icons.chat_bubble_outline_rounded,
                () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ChatScreen()))),
            _MenuEntry('Disposisi', Icons.forward_to_inbox_outlined,
                () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DisposisiScreen()))),
          ],
        ),
        if (isTu || isKoperasi || isKurikulum || isAdmin) ...[
          const SizedBox(height: 20),
          _SectionTitle(title: 'Manajemen & Unit', tokens: tokens),
          const SizedBox(height: 10),
          _MenuGrid(
            tokens: tokens,
            items: [
              if (isTu)
                _MenuEntry('Tata Usaha', Icons.mark_email_read_outlined,
                    () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TataUsahaScreen()))),
              if (isKoperasi)
                _MenuEntry('Koperasi POS', Icons.point_of_sale_rounded,
                    () => Navigator.push(context, MaterialPageRoute(builder: (_) => const KoperasiScreen()))),
              if (isKurikulum)
                _MenuEntry('Review Adm.', Icons.fact_check_outlined,
                    () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ReviewAdministrasiScreen()))),
              if (isAdmin)
                _MenuEntry('Panel Admin', Icons.admin_panel_settings_outlined,
                    () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminPanelScreen()))),
            ],
          ),
        ],
        const SizedBox(height: 22),
        _SectionTitle(title: 'Tampilan Aplikasi (PWA)', tokens: tokens),
        const SizedBox(height: 10),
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
                  Row(
                    children: [
                      Icon(Icons.dark_mode_outlined, size: 20, color: tokens.primary),
                      const SizedBox(width: 10),
                      Text(
                        'Mode Gelap',
                        style: TextStyle(fontWeight: FontWeight.w600, color: tokens.textPrimary),
                      ),
                    ],
                  ),
                  Switch(
                    value: themeController.isDark,
                    activeColor: tokens.primary,
                    onChanged: (val) => themeController.setDarkMode(val),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Tema Warna',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: tokens.textSecondary),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: AppColorTheme.values.map((t) {
                  final selected = themeController.colorTheme == t;
                  final swatch = AppTheme.tokensFor(t, false).primary;
                  return ChoiceChip(
                    label: Text(t.label),
                    selected: selected,
                    avatar: CircleAvatar(backgroundColor: swatch, radius: 7),
                    selectedColor: tokens.primarySoft,
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: selected ? tokens.primary : tokens.textSecondary,
                    ),
                    side: BorderSide(color: selected ? tokens.primary : tokens.borderColor),
                    onSelected: (_) => themeController.setColorTheme(t),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ],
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

class _MenuEntry {
  const _MenuEntry(this.title, this.icon, this.onTap);
  final String title;
  final IconData icon;
  final VoidCallback onTap;
}

class _MenuGrid extends StatelessWidget {
  const _MenuGrid({required this.items, required this.tokens});

  final List<_MenuEntry> items;
  final AppThemeTokens tokens;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 1.05,
      ),
      itemBuilder: (context, index) {
        final item = items[index];
        return InkWell(
          onTap: item.onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: tokens.bgSurface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: tokens.borderSubtle),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: tokens.primarySoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(item.icon, size: 22, color: tokens.primary),
                ),
                const SizedBox(height: 8),
                Text(
                  item.title,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: tokens.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
