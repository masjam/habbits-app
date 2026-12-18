import 'dart:async';
import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _api = ApiService();
  bool _loading = true;
  List<dynamic> _conversations = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await _api.getChatConversations();
    if (!mounted) return;
    setState(() {
      _conversations = (res?['conversations'] as List?) ?? [];
      _loading = false;
    });
  }

  Future<void> _openNewDirectDialog() async {
    final res = await _api.getChatContacts();
    if (!mounted) return;
    final contacts = (res?['data']?['contacts'] as List?) ?? [];
    await showModalBottomSheet(
      context: context,
      backgroundColor: AppThemeTokens.of(context).bgSurface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: contacts.length,
        itemBuilder: (ctx, i) {
          final c = contacts[i] as Map<String, dynamic>;
          return ListTile(
            leading: CircleAvatar(
              backgroundColor: AppThemeTokens.of(context).primarySoft,
              child: Text(
                (c['name']?.toString() ?? '?').isNotEmpty ? c['name'].toString()[0].toUpperCase() : '?',
                style: TextStyle(color: AppThemeTokens.of(context).primary, fontWeight: FontWeight.bold),
              ),
            ),
            title: Text(c['name']?.toString() ?? ''),
            subtitle: Text(c['divisi']?.toString() ?? 'Pegawai'),
            onTap: () async {
              Navigator.pop(ctx);
              final started = await _api.startDirectChat(c['id'] as int);
              final conv = started['data']?['conversation'] ?? started['conversation'];
              if (!mounted) return;
              if (conv is Map<String, dynamic>) {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ChatRoomScreen(
                      conversationId: conv['id'] as int,
                      title: conv['name']?.toString() ?? c['name']?.toString() ?? 'Chat',
                    ),
                  ),
                );
                _load();
              } else {
                _load();
              }
            },
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);

    return Scaffold(
      backgroundColor: tokens.bgBase,
      appBar: AppBar(title: const Text('Chat Pegawai')),
      floatingActionButton: FloatingActionButton(
        onPressed: _openNewDirectDialog,
        backgroundColor: tokens.primary,
        foregroundColor: Colors.white,
        child: const Icon(Icons.chat_outlined),
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: tokens.primary))
          : _conversations.isEmpty
              ? Center(child: Text('Belum ada percakapan.', style: TextStyle(color: tokens.textMuted)))
              : RefreshIndicator(
                  onRefresh: _load,
                  color: tokens.primary,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _conversations.length,
                    itemBuilder: (context, index) {
                      final conv = _conversations[index] as Map<String, dynamic>;
                      final unread = (conv['unread_count'] as num?)?.toInt() ?? 0;
                      final lastMsg = conv['last_message']?['message']?.toString() ?? 'Belum ada pesan';

                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(
                          color: tokens.bgSurface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: tokens.borderSubtle),
                        ),
                        child: ListTile(
                          onTap: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ChatRoomScreen(
                                  conversationId: conv['id'] as int,
                                  title: conv['name']?.toString() ?? 'Chat',
                                ),
                              ),
                            );
                            _load();
                          },
                          leading: CircleAvatar(
                            backgroundColor: tokens.primarySoft,
                            child: Icon(
                              conv['type'] == 'group' ? Icons.groups_outlined : Icons.person_outline,
                              color: tokens.primary,
                            ),
                          ),
                          title: Text(
                            conv['name']?.toString() ?? 'Percakapan',
                            style: TextStyle(fontWeight: FontWeight.w700, color: tokens.textPrimary),
                          ),
                          subtitle: Text(
                            lastMsg,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 13, color: tokens.textSecondary),
                          ),
                          trailing: unread > 0
                              ? CircleAvatar(
                                  radius: 12,
                                  backgroundColor: tokens.primary,
                                  child: Text('$unread', style: const TextStyle(color: Colors.white, fontSize: 11)),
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

class ChatRoomScreen extends StatefulWidget {
  const ChatRoomScreen({super.key, required this.conversationId, required this.title});

  final int conversationId;
  final String title;

  @override
  State<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends State<ChatRoomScreen> {
  final _api = ApiService();
  final _msgCtrl = TextEditingController();
  bool _loading = true;
  bool _sending = false;
  List<dynamic> _messages = [];
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    _load(markRead: true);
    _pollTimer = Timer.periodic(const Duration(seconds: 6), (_) => _load());
  }

  Future<void> _load({bool markRead = false}) async {
    final res = await _api.getChatMessages(widget.conversationId);
    if (markRead) {
      await _api.markChatRead(widget.conversationId);
    }
    if (!mounted) return;
    setState(() {
      _messages = (res?['messages'] as List?) ?? [];
      _loading = false;
    });
  }

  Future<void> _send() async {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty) return;
    setState(() => _sending = true);
    final res = await _api.sendChatMessage(widget.conversationId, text);
    if (!mounted) return;
    setState(() => _sending = false);
    if (res['success'] == true) {
      _msgCtrl.clear();
      _load();
    }
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _msgCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);

    return Scaffold(
      backgroundColor: tokens.bgBase,
      appBar: AppBar(title: Text(widget.title)),
      body: Column(
        children: [
          Expanded(
            child: _loading
                ? Center(child: CircularProgressIndicator(color: tokens.primary))
                : RefreshIndicator(
                    onRefresh: _load,
                    color: tokens.primary,
                    child: ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _messages.length,
                      itemBuilder: (context, index) {
                        final m = _messages[index] as Map<String, dynamic>;
                        final sender = m['sender']?['name']?.toString() ?? '';
                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: tokens.bgSurface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: tokens.borderSubtle),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (sender.isNotEmpty)
                                Text(
                                  sender,
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: tokens.primary),
                                ),
                              const SizedBox(height: 4),
                              Text(m['message']?.toString() ?? '[Lampiran]', style: TextStyle(color: tokens.textPrimary)),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            decoration: BoxDecoration(
              color: tokens.bgSurface,
              border: Border(top: BorderSide(color: tokens.borderSubtle)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _msgCtrl,
                    decoration: const InputDecoration(hintText: 'Tulis pesan...', isDense: true),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _sending ? null : _send,
                  style: IconButton.styleFrom(backgroundColor: tokens.primary, foregroundColor: Colors.white),
                  icon: const Icon(Icons.send_rounded),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
