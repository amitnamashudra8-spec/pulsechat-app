import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

class ChatScreen extends StatefulWidget {
  final Map<String, dynamic> me, peer;
  const ChatScreen({super.key, required this.me, required this.peer});
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  List msgs = [];
  final _ctrl = TextEditingController();
  final _scroll = ScrollController();
  final _picker = ImagePicker();
  String _reply = '';
  bool _peerTyping = false, _blocked = false, _showEmoji = false;
  Timer? _typeTimer, _pollTimer;

  @override
  void initState() {
    super.initState();
    _blocked = widget.peer['blocked'] == true;
    _load();
    _setupSocketListeners();
    _pollTimer = Timer.periodic(const Duration(seconds: 3), (_) => _load());
  }

  void _setupSocketListeners() {
    final s = ApiService.socket;
    if (s == null) return;
    s.on('new-message', _onSockMsg);
    s.on('message-sent-ack', _onSockMsg);
    s.on('peer-typing', _onSockType);
    s.on('messages-seen', _onSockSeen);
    s.on('message-deleted', _onSockDel);
  }

  void _onSockMsg(dynamic d) {
    final m = Map<String, dynamic>.from(d);
    final pPhone = widget.peer['phone'];
    final mPhone = widget.me['phone'];
    if ((m['sender'] == pPhone && m['receiver'] == mPhone) || (m['sender'] == mPhone && m['receiver'] == pPhone)) {
      if (!mounted) return;
      if (!msgs.any((x) => x['id'] == m['id'])) {
        setState(() => msgs.add(m));
        _scrollBottom();
      }
      if (m['sender'] == pPhone) {
        ApiService.socket?.emit('mark-seen', {'me': mPhone, 'peer': pPhone});
      }
    }
  }

  void _onSockType(dynamic d) {
    if (d['from'] == widget.peer['phone'] && mounted) {
      setState(() => _peerTyping = d['isTyping'] == true);
    }
  }

  void _onSockSeen(dynamic d) {
    if (d['by'] == widget.peer['phone'] && mounted) {
      setState(() {
        for (var m in msgs) {
          if (m['sender'] == widget.me['phone']) m['seen'] = 1;
        }
      });
    }
  }

  void _onSockDel(dynamic d) {
    if (mounted) setState(() => msgs.removeWhere((m) => m['id'] == d['id']));
  }

  @override
  void dispose() {
    _typeTimer?.cancel();
    _pollTimer?.cancel();
    final s = ApiService.socket;
    if (s != null) {
      s.off('new-message', _onSockMsg);
      s.off('message-sent-ack', _onSockMsg);
      s.off('peer-typing', _onSockType);
      s.off('messages-seen', _onSockSeen);
      s.off('message-deleted', _onSockDel);
    }
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final res = await ApiService.get('/api/messages?u1=${Uri.encodeComponent(widget.me['phone'])}&u2=${Uri.encodeComponent(widget.peer['phone'])}');
      if (!mounted) return;
      setState(() => msgs = res);
    } catch (_) {}
  }

  void _scrollBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scroll.hasClients) _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 220), curve: Curves.easeOut);
    });
  }

  void _onTextChanged(String val) {
    setState(() {});
    ApiService.socket?.emit('typing', {'to': widget.peer['phone'], 'from': widget.me['phone'], 'isTyping': true});
    _typeTimer?.cancel();
    _typeTimer = Timer(const Duration(milliseconds: 1400), () {
      ApiService.socket?.emit('typing', {'to': widget.peer['phone'], 'from': widget.me['phone'], 'isTyping': false});
    });
  }

  Future<void> _send({String type = 'text', String text = '', String media = ''}) async {
    if (_blocked) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Unblock user first to message')));
      return;
    }
    if (type == 'text' && text.trim().isEmpty) return;
    _ctrl.clear();
    final rep = _reply;
    setState(() { _reply = ''; _showEmoji = false; });

    final payload = {
      'sender': widget.me['phone'],
      'receiver': widget.peer['phone'],
      'msg_type': type,
      'text': text.trim(),
      'media_data': media,
      'reply_to': rep,
    };

    if (ApiService.socket != null && ApiService.socket!.connected) {
      ApiService.socket!.emit('send-message', payload);
    } else {
      await ApiService.post('/api/dm-send', payload);
      _load();
    }
  }

  Future<void> _sendPhoto() async {
    final f = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 55, maxWidth: 700);
    if (f == null) return;
    final b64 = 'data:image/jpeg;base64,${base64Encode(await f.readAsBytes())}';
    _send(type: 'image', text: 'Photo', media: b64);
  }

  void _showMsgActions(Map m) {
    final isMe = m['sender'] == widget.me['phone'];
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (_) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: ['❤️', '😂', '🔥', '👍', '🙏'].map((e) => GestureDetector(
              onTap: () { setState(() => m['reaction'] = e); Navigator.pop(context); },
              child: Container(padding: const EdgeInsets.all(10), decoration: const BoxDecoration(color: AppColors.surface2, shape: BoxShape.circle), child: Text(e, style: const TextStyle(fontSize: 22))),
            )).toList(),
          ),
          const SizedBox(height: 12),
          ListTile(
            leading: const Icon(Icons.reply_rounded, color: AppColors.mint),
            title: const Text('Reply'),
            onTap: () { setState(() => _reply = (m['text'] ?? '').toString()); Navigator.pop(context); },
          ),
          ListTile(
            leading: const Icon(Icons.copy_rounded, color: AppColors.muted),
            title: const Text('Copy Text'),
            onTap: () { Clipboard.setData(ClipboardData(text: (m['text'] ?? '').toString())); Navigator.pop(context); },
          ),
          if (isMe)
            ListTile(
              leading: const Icon(Icons.delete_outline, color: AppColors.danger),
              title: const Text('Delete for everyone', style: TextStyle(color: AppColors.danger)),
              onTap: () async {
                Navigator.pop(context);
                await ApiService.post('/api/delete-message', {'id': m['id'], 'me': widget.me['phone'], 'peer': widget.peer['phone']});
                setState(() => msgs.removeWhere((x) => x['id'] == m['id']));
              },
            ),
        ]),
      ),
    );
  }

  void _reportDialog() {
    final rc = TextEditingController();
    showDialog(context: context, builder: (_) => AlertDialog(
      backgroundColor: AppColors.surface,
      title: Text('Report ${widget.peer['name']}'),
      content: TextField(controller: rc, decoration: const InputDecoration(hintText: 'Reason (e.g. Spam / Harassment)')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger, foregroundColor: Colors.white),
          onPressed: () async {
            await ApiService.post('/api/report', {
              'reporter': widget.me['phone'],
              'target': widget.peer['phone'],
              'targetType': 'user',
              'reason': rc.text.trim().isEmpty ? 'Reported by user' : rc.text.trim(),
            });
            if (mounted) { Navigator.pop(context); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Report sent to Admin Panel'))); }
          },
          child: const Text('Submit Report'),
        ),
      ],
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(children: [
          PulseAvatar(avatarBase64: widget.peer['avatar'], name: widget.peer['name'], radius: 19, isOnline: widget.peer['online'] == true),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(widget.peer['name'], overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700)),
            Text(_blocked ? 'blocked' : (_peerTyping ? 'typing...' : (widget.peer['online'] == true ? 'online' : 'offline')), style: TextStyle(fontSize: 12, color: _peerTyping || widget.peer['online'] == true ? AppColors.mint : AppColors.muted)),
          ])),
        ]),
        actions: [
          PopupMenuButton<String>(
            color: AppColors.surface2,
            onSelected: (v) async {
              if (v == 'blk') {
                final act = _blocked ? 'unblock' : 'block';
                await ApiService.post('/api/block', {'blocker': widget.me['phone'], 'blocked': widget.peer['phone'], 'action': act});
                setState(() => _blocked = !_blocked);
              }
              if (v == 'rep') _reportDialog();
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: 'blk', child: Text(_blocked ? 'Unblock User' : 'Block User')),
              const PopupMenuItem(value: 'rep', child: Text('Report User', style: TextStyle(color: AppColors.danger))),
            ],
          ),
        ],
      ),
      body: Column(children: [
        Expanded(
          child: ListView.builder(
            controller: _scroll,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            itemCount: msgs.length,
            itemBuilder: (_, i) {
              final m = msgs[i];
              final isMe = m['sender'] == widget.me['phone'];
              final img = (m['media_data'] ?? '').toString();
              final rep = (m['reply_to'] ?? '').toString();
              return Dismissible(
                key: ValueKey('${m['id']}_$i'),
                direction: DismissDirection.startToEnd,
                confirmDismiss: (_) async {
                  HapticFeedback.lightImpact();
                  setState(() => _reply = (m['text'] ?? '').toString());
                  return false;
                },
                background: const Align(alignment: Alignment.centerLeft, child: Padding(padding: EdgeInsets.only(left: 16), child: Icon(Icons.reply_rounded, color: AppColors.mint))),
                child: GestureDetector(
                  onLongPress: () => _showMsgActions(m),
                  onTap: () => _showMsgActions(m),
                  child: Align(
                    alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 7),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
                      decoration: BoxDecoration(
                        gradient: isMe ? const LinearGradient(colors: [Color(0xFF007F5F), Color(0xFF005F73)]) : null,
                        color: isMe ? null : AppColors.surface2,
                        borderRadius: BorderRadius.only(
                          topLeft: const Radius.circular(18),
                          topRight: const Radius.circular(18),
                          bottomLeft: Radius.circular(isMe ? 18 : 4),
                          bottomRight: Radius.circular(isMe ? 4 : 18),
                        ),
                      ),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                        if (rep.isNotEmpty)
                          Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(bottom: 5),
                            padding: const EdgeInsets.all(7),
                            decoration: BoxDecoration(color: Colors.black26, borderRadius: BorderRadius.circular(8), border: const Border(left: BorderSide(color: AppColors.mint, width: 3))),
                            child: Text(rep, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: Colors.white70)),
                          ),
                        if (m['msg_type'] == 'image' && img.isNotEmpty)
                          Padding(padding: const EdgeInsets.only(bottom: 4), child: ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.memory(base64Decode(img.split(',').last), height: 190, fit: BoxFit.cover))),
                        if ((m['text'] ?? '').toString().isNotEmpty && m['msg_type'] != 'image')
                          Text(m['text'], style: const TextStyle(fontSize: 15, height: 1.35)),
                        const SizedBox(height: 3),
                        Row(mainAxisSize: MainAxisSize.min, children: [
                          if (m['reaction'] != null) ...[Text(m['reaction'], style: const TextStyle(fontSize: 13)), const SizedBox(width: 6)],
                          if (isMe) Icon(Icons.done_all, size: 15, color: m['seen'] == 1 ? AppColors.blueTick : Colors.white60),
                        ]),
                      ]),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        if (_reply.isNotEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            color: AppColors.surface,
            child: Row(children: [
              Expanded(child: Text('Replying: $_reply', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.mint, fontSize: 13))),
              GestureDetector(onTap: () => setState(() => _reply = ''), child: const Icon(Icons.close, size: 18)),
            ]),
          ),
        if (_showEmoji)
          Container(
            height: 52,
            color: AppColors.surface,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              children: ['😀', '😂', '😍', '🔥', '❤️', '👍', '🙏', '😭', '😎', '🎉', '💯', '🚀'].map((e) => IconButton(
                icon: Text(e, style: const TextStyle(fontSize: 24)),
                onPressed: () { _ctrl.text += e; setState(() {}); },
              )).toList(),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 6, 10, 12),
          child: Row(children: [
            Expanded(
              child: TextField(
                controller: _ctrl,
                onChanged: _onTextChanged,
                decoration: InputDecoration(
                  hintText: 'Message...',
                  hintStyle: const TextStyle(color: AppColors.muted),
                  prefixIcon: IconButton(icon: const Icon(Icons.sentiment_satisfied_alt_outlined, color: AppColors.muted), onPressed: () => setState(() => _showEmoji = !_showEmoji)),
                  suffixIcon: IconButton(icon: const Icon(Icons.photo_outlined, color: AppColors.muted), onPressed: _sendPhoto),
                  filled: true,
                  fillColor: AppColors.surface,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(26), borderSide: BorderSide.none),
                ),
              ),
            ),
            const SizedBox(width: 8),
            CircleAvatar(
              radius: 24,
              backgroundColor: AppColors.mint,
              child: IconButton(icon: const Icon(Icons.send_rounded, color: Color(0xFF04140E)), onPressed: () => _send(text: _ctrl.text)),
            ),
          ]),
        ),
      ]),
    );
  }
}
