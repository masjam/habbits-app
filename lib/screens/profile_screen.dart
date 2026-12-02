import 'package:flutter/material.dart';
import '../models/user.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import 'edit_profile_screen.dart';
import 'haid_history_screen.dart';
import 'login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final ApiService _apiService = ApiService();
  bool _isLoading = true;
  User? _user;
  bool _isSedangHaid = false;
  bool _isToggling = false;

  @override
  void initState() {
    super.initState();
    _fetchProfile();
  }

  Future<void> _fetchProfile() async {
    setState(() => _isLoading = true);
    final user = await _apiService.getUserProfile();
    final dashboard = await _apiService.getDashboardData();

    if (mounted) {
      setState(() {
        _user = user;
        _isSedangHaid = dashboard?.isSedangHaid ?? false;
        _isLoading = false;
      });
    }
  }

  Future<void> _toggleHaid(bool value) async {
    setState(() => _isToggling = true);
    final result = await _apiService.toggleHaid();

    if (mounted) {
      setState(() {
        _isToggling = false;
        if (result['success'] == true) {
          _isSedangHaid = result['is_active'];
        }
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result['message']),
          backgroundColor: result['success'] == true ? AppThemeTokens.of(context).primary : Colors.red,
        ),
      );
    }
  }

  Future<void> _showChangePasswordDialog() async {
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    bool submitting = false;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Ubah Password'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: currentCtrl,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Password Saat Ini'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: newCtrl,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Password Baru'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: confirmCtrl,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Konfirmasi Password Baru'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: submitting ? null : () => Navigator.pop(ctx), child: const Text('Batal')),
            ElevatedButton(
              onPressed: submitting
                  ? null
                  : () async {
                      setDialogState(() => submitting = true);
                      final res = await _apiService.updatePassword(
                        currentCtrl.text,
                        newCtrl.text,
                        confirmCtrl.text,
                      );
                      if (res['success'] == true && ctx.mounted) {
                        Navigator.pop(ctx);
                      }
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(res['message'] ?? ''),
                          backgroundColor: res['success'] == true ? AppThemeTokens.of(context).primary : Colors.red,
                        ),
                      );
                    },
              child: submitting
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _logout() async {
    await _apiService.logout();
    if (mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);

    if (_isLoading) {
      return Scaffold(
        backgroundColor: tokens.bgBase,
        body: Center(child: CircularProgressIndicator(color: tokens.primary)),
      );
    }

    if (_user == null) {
      return Scaffold(
        backgroundColor: tokens.bgBase,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('Gagal memuat profil', style: TextStyle(color: tokens.textPrimary)),
              const SizedBox(height: 12),
              ElevatedButton(onPressed: _fetchProfile, child: const Text('Coba Lagi')),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: tokens.bgBase,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: tokens.bgSurface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: tokens.borderSubtle),
            ),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 44,
                  backgroundColor: tokens.primarySoft,
                  child: Text(
                    _user!.name.isNotEmpty ? _user!.name[0].toUpperCase() : '?',
                    style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800, color: tokens.primary),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  _user!.name,
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: tokens.textPrimary),
                ),
                const SizedBox(height: 4),
                Text(_user!.email, style: TextStyle(fontSize: 14, color: tokens.textMuted)),
                if (_user!.divisi != null && _user!.divisi!.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: tokens.primarySoft, borderRadius: BorderRadius.circular(20)),
                    child: Text(
                      _user!.divisi!,
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: tokens.primary),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () async {
                        final updated = await Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => EditProfileScreen(user: _user!)),
                        );
                        if (updated == true) _fetchProfile();
                      },
                      icon: const Icon(Icons.edit, size: 17),
                      label: const Text('Edit Profil'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: tokens.primary,
                        side: BorderSide(color: tokens.borderColor),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: _showChangePasswordDialog,
                      icon: const Icon(Icons.lock_reset, size: 17),
                      label: const Text('Ubah Password'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: tokens.textSecondary,
                        side: BorderSide(color: tokens.borderColor),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            decoration: BoxDecoration(
              color: tokens.bgSurface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: tokens.borderSubtle),
            ),
            child: Column(
              children: [
                if (_user!.nip != null && _user!.nip!.isNotEmpty) ...[
                  ListTile(
                    leading: Icon(Icons.badge_outlined, color: tokens.primary),
                    title: Text('NIP', style: TextStyle(color: tokens.textPrimary)),
                    trailing: Text(_user!.nip!, style: TextStyle(fontWeight: FontWeight.w600, color: tokens.textSecondary)),
                  ),
                  Divider(height: 1, color: tokens.borderSubtle),
                ],
                ListTile(
                  leading: Icon(Icons.person_outline, color: tokens.primary),
                  title: Text('Jenis Kelamin', style: TextStyle(color: tokens.textPrimary)),
                  trailing: Text(
                    _user!.gender == 'P' ? 'Perempuan' : 'Laki-laki',
                    style: TextStyle(fontWeight: FontWeight.w600, color: tokens.textSecondary),
                  ),
                ),
                if (_user!.phone != null && _user!.phone!.isNotEmpty) ...[
                  Divider(height: 1, color: tokens.borderSubtle),
                  ListTile(
                    leading: Icon(Icons.phone_outlined, color: tokens.primary),
                    title: Text('Nomor WhatsApp', style: TextStyle(color: tokens.textPrimary)),
                    trailing: Text(_user!.phone!, style: TextStyle(fontWeight: FontWeight.w600, color: tokens.textSecondary)),
                  ),
                ],
                if (_user!.gender == 'P') ...[
                  Divider(height: 1, color: tokens.borderSubtle),
                  ListTile(
                    leading: const Icon(Icons.water_drop, color: Colors.pink),
                    title: Text('Mode Haid', style: TextStyle(color: tokens.textPrimary)),
                    subtitle: Text('Aktifkan jika sedang berhalangan', style: TextStyle(color: tokens.textMuted)),
                    trailing: _isToggling
                        ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
                        : Switch(value: _isSedangHaid, activeColor: Colors.pink, onChanged: _toggleHaid),
                  ),
                  Divider(height: 1, color: tokens.borderSubtle),
                  ListTile(
                    leading: const Icon(Icons.history, color: Colors.pink),
                    title: Text('Riwayat Haid', style: TextStyle(color: tokens.textPrimary)),
                    trailing: Icon(Icons.chevron_right, color: tokens.textMuted),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HaidHistoryScreen())),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Keluar'),
                  content: const Text('Apakah Anda yakin ingin keluar?'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
                    TextButton(
                      onPressed: () {
                        Navigator.pop(context);
                        _logout();
                      },
                      style: TextButton.styleFrom(foregroundColor: Colors.red),
                      child: const Text('Keluar'),
                    ),
                  ],
                ),
              );
            },
            icon: const Icon(Icons.logout),
            label: const Text('Keluar'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.withOpacity(0.1),
              foregroundColor: Colors.red,
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ],
      ),
    );
  }
}
