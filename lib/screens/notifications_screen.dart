import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(res['message'] ?? 'Semua notifikasi ditandai dibaca.')),
    );
    _load();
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
              icon: Icon(Icons.done_all, size: 18, color: tokens.primary),
              label: Text('Baca Semua', style: TextStyle(color: tokens.primary)),
            ),
        ],
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: tokens.primary))
          : _items.isEmpty
              ? Center(
                  child: Text('Belum ada notifikasi.', style: TextStyle(color: tokens.textMuted)),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  color: tokens.primary,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _items.length,
                    itemBuilder: (context, index) {
                      final n = _items[index] as Map<String, dynamic>;
                      final isUnread = n['read_at'] == null;
                      final payload = (n['data'] is Map) ? n['data'] as Map<String, dynamic> : <String, dynamic>{};
                      final title = payload['title']?.toString() ?? 'Notifikasi';
                      final body = payload['message']?.toString() ?? payload['body']?.toString() ?? '';

                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(
                          color: isUnread ? tokens.primarySoft : tokens.bgSurface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: isUnread ? tokens.primary.withOpacity(0.35) : tokens.borderSubtle),
                        ),
                        child: ListTile(
                          onTap: isUnread ? () => _markRead(n['id'].toString()) : null,
                          leading: CircleAvatar(
                            backgroundColor: isUnread ? tokens.primary : tokens.bgSurface2,
                            child: Icon(
                              isUnread ? Icons.mark_email_unread_outlined : Icons.notifications_none,
                              color: isUnread ? Colors.white : tokens.textMuted,
                              size: 20,
                            ),
                          ),
                          title: Text(
                            title,
                            style: TextStyle(
                              fontWeight: isUnread ? FontWeight.w700 : FontWeight.w600,
                              color: tokens.textPrimary,
                            ),
                          ),
                          subtitle: body.isNotEmpty
                              ? Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text(body, style: TextStyle(fontSize: 13, color: tokens.textSecondary)),
                                )
                              : null,
                          trailing: isUnread
                              ? Container(
                                  width: 9,
                                  height: 9,
                                  decoration: BoxDecoration(color: tokens.primary, shape: BoxShape.circle),
                                )
                              : null,
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
