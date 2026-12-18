import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_badge.dart';
import '../widgets/app_card.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/app_skeleton.dart';
import '../widgets/app_toast.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key, this.openBroadcastOnStart = false});

  final bool openBroadcastOnStart;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final _api = ApiService();
  bool _loading = true;
  List<dynamic> _items = [];
  int _unreadCount = 0;

  @override
  void initState() {
    super.initState();
    _load();
    if (widget.openBroadcastOnStart) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _showBroadcastDialog());
    }
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await _api.getNotifications();
    if (!mounted) return;
    final data = res?['data'] as Map<String, dynamic>?;
    setState(() {
      _items = (data?['notifications']?['data'] as List?) ?? [];
      _unreadCount = (data?['unread_count'] as num?)?.toInt() ?? 0;
      _loading = false;
    });
  }

  Future<void> _markRead(String id) async {
    await _api.markNotificationRead(id);
    _load();
  }

  Future<void> _markAllRead() async {
    final res = await _api.markAllNotificationsRead();
    if (!mounted) return;
    AppToast.show(context, (res['message'] ?? 'Semua notifikasi ditandai dibaca.').toString(), isSuccess: true);
    _load();
  }

  Future<void> _showBroadcastDialog() async {
    final titleCtrl = TextEditingController();
    final bodyCtrl = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Buat Pengumuman'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Judul Pengumuman')),
            const SizedBox(height: 10),
            TextField(controller: bodyCtrl, maxLines: 3, decoration: const InputDecoration(labelText: 'Isi Pengumuman')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () async {
              final title = titleCtrl.text.trim();
              final body = bodyCtrl.text.trim();
              if (title.isEmpty || body.isEmpty) return;
              Navigator.pop(ctx);
              final res = await _api.sendBroadcastAnnouncement(title, body);
              if (!mounted) return;
              final ok = res['success'] == true;
              AppToast.show(context, (res['message'] ?? 'Pengumuman dikirim.').toString(), isSuccess: ok, isError: !ok);
              if (ok) _load();
            },
            child: const Text('Kirim'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);

    return Scaffold(
      backgroundColor: tokens.bgBase,
      appBar: AppBar(
        title: const Text('Pesan & Notifikasi'),
        actions: [
          if (_unreadCount > 0)
            TextButton.icon(
              onPressed: _markAllRead,
              icon: Icon(Icons.done_all, size: 17, color: tokens.primary),
              label: Text('Baca Semua', style: TextStyle(color: tokens.primary, fontSize: 12.5)),
            ),
        ],
      ),
      body: _loading
          ? ListView(
              padding: const EdgeInsets.all(14),
              children: const [
                AppSkeletonCard(lines: 2),
                SizedBox(height: 10),
                AppSkeletonCard(lines: 2),
              ],
            )
          : _items.isEmpty
              ? AppEmptyState(
                  title: 'Belum Ada Notifikasi',
                  message: 'Notifikasi dan pengumuman instansi akan muncul di sini.',
                  icon: Icons.notifications_none_rounded,
                  actionLabel: 'Muat Ulang',
                  onAction: _load,
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  color: tokens.primary,
                  child: ListView.separated(
                    padding: const EdgeInsets.all(14),
                    itemCount: _items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final n = _items[index] as Map<String, dynamic>;
                      final isUnread = n['read_at'] == null;
                      final payload = (n['data'] is Map) ? n['data'] as Map<String, dynamic> : <String, dynamic>{};
                      final title = payload['title']?.toString() ?? 'Notifikasi';
                      final body = payload['message']?.toString() ?? payload['body']?.toString() ?? '';

                      return AppCard(
                        color: isUnread ? tokens.primarySoft : tokens.bgSurface,
                        borderColor: isUnread ? tokens.primary.withOpacity(0.35) : tokens.borderSubtle,
                        onTap: isUnread ? () => _markRead(n['id'].toString()) : null,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              radius: 17,
                              backgroundColor: isUnread ? tokens.primary : tokens.bgCardSubtle,
                              child: Icon(
                                isUnread ? Icons.mark_email_unread_outlined : Icons.notifications_none,
                                color: isUnread ? Colors.white : tokens.textMuted,
                                size: 17,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          title,
                                          style: TextStyle(
                                            fontWeight: isUnread ? FontWeight.w700 : FontWeight.w600,
                                            fontSize: 13,
                                            color: tokens.textPrimary,
                                          ),
                                        ),
                                      ),
                                      if (isUnread) const AppBadge('Baru', variant: AppBadgeVariant.primary),
                                    ],
                                  ),
                                  if (body.isNotEmpty) ...[
                                    const SizedBox(height: 3),
                                    Text(body, style: TextStyle(fontSize: 12, color: tokens.textSecondary)),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
