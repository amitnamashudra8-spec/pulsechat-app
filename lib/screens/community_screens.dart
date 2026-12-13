import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import 'auth_screen.dart';

class GroupChatScreen extends StatefulWidget {
  final Map<String, dynamic> group, me;
  const GroupChatScreen({super.key, required this.group, required this.me});
  @override
  State<GroupChatScreen> createState() => _GroupChatScreenState();
}

class _GroupChatScreenState extends State<GroupChatScreen> {
  List msgs = [];
  final _ctrl = TextEditingController();
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _load();
    _t = Timer.periodic(const Duration(seconds: 2), (_) => _load());
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final d = await ApiService.get('/api/group-messages?groupId=${widget.group['id']}');
      if (mounted) setState(() => msgs = d);
    } catch (_) {}
  }

  Future<void> _send() async {
    final txt = _ctrl.text.trim();
    if (txt.isEmpty) return;
    _ctrl.clear();
    try {
      final d = await ApiService.post('/api/group-messages', {
        'groupId': widget.group['id'],
        'sender': widget.me['phone'],
        'text': txt,
      });
      if (d['error'] != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(d['error'])));
      }
      _load();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(children: [
          CircleAvatar(radius: 19, backgroundColor: const Color(0xFF0D3B2E), child: const Icon(Icons.groups_rounded, color: AppColors.mint)),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(widget.group['name'] ?? 'Group', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            Text('${(widget.group['members'] as List? ?? []).length} members', style: const TextStyle(fontSize: 11.5, color: AppColors.muted)),
          ])),
        ]),
        actions: [
          IconButton(
            icon: const Icon(Icons.flag_outlined, color: AppColors.muted),
            onPressed: () async {
              await ApiService.post('/api/report', {
                'reporter': widget.me['phone'],
                'target': widget.group['name'],
                'targetType': 'group',
                'reason': 'Reported from Group Chat',
              });
              if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Group reported to moderators')));
            },
          ),
        ],
      ),
      body: Column(children: [
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(14),
            itemCount: msgs.length,
            itemBuilder: (_, i) {
              final m = msgs[i];
              final isMe = m['sender'] == widget.me['phone'];
              return Align(
                alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
                  decoration: BoxDecoration(
                    gradient: isMe ? const LinearGradient(colors: [Color(0xFF007F5F), Color(0xFF005F73)]) : null,
                    color: isMe ? null : AppColors.surface2,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    if (!isMe) Text(m['sender_name'] ?? m['sender'], style: const TextStyle(color: AppColors.mint, fontSize: 11.5, fontWeight: FontWeight.w700)),
                    Text(m['text'] ?? '', style: const TextStyle(fontSize: 14.5)),
                  ]),
                ),
              );
            },
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
          child: Row(children: [
            Expanded(
              child: TextField(
                controller: _ctrl,
                decoration: InputDecoration(
                  hintText: 'Message group...',
                  hintStyle: const TextStyle(color: AppColors.muted),
                  filled: true,
                  fillColor: AppColors.surface,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(26), borderSide: BorderSide.none),
                ),
              ),
            ),
            const SizedBox(width: 8),
            CircleAvatar(
              radius: 24,
              backgroundColor: AppColors.mint,
              child: IconButton(icon: const Icon(Icons.send_rounded, color: Color(0xFF04140E)), onPressed: _send),
            ),
          ]),
        ),
      ]),
    );
  }
}

class ChannelScreen extends StatefulWidget {
  final Map<String, dynamic> channel, me;
  const ChannelScreen({super.key, required this.channel, required this.me});
  @override
  State<ChannelScreen> createState() => _ChannelScreenState();
}

class _ChannelScreenState extends State<ChannelScreen> {
  List posts = [];
  final _ctrl = TextEditingController();
  final _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final d = await ApiService.get('/api/channel-posts?channelId=${widget.channel['id']}');
      if (mounted) setState(() => posts = d);
    } catch (_) {}
  }

  Future<void> _post({String img = ''}) async {
    final t = _ctrl.text.trim();
    if (t.isEmpty && img.isEmpty) return;
    _ctrl.clear();
    await ApiService.post('/api/channel-posts', {'channelId': widget.channel['id'], 'text': t, 'image_data': img});
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final isOwner = widget.channel['owner_phone'] == widget.me['phone'];
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(children: [
          CircleAvatar(radius: 19, backgroundColor: const Color(0xFF0D3B2E), child: const Icon(Icons.campaign_rounded, color: AppColors.mint)),
          const SizedBox(width: 10),
          Expanded(child: Row(children: [
            Flexible(child: Text(widget.channel['name'] ?? 'Channel', overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700))),
            if (widget.channel['is_verified'] == 1) ...[const SizedBox(width: 5), const Icon(Icons.verified_rounded, color: AppColors.cyan, size: 18)],
          ])),
        ]),
        actions: [
          IconButton(
            icon: const Icon(Icons.flag_outlined, color: AppColors.muted),
            onPressed: () async {
              await ApiService.post('/api/report', {'reporter': widget.me['phone'], 'target': widget.channel['name'], 'targetType': 'channel', 'reason': 'Channel reported'});
              if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Channel reported')));
            },
          ),
        ],
      ),
      body: Column(children: [
        Expanded(
          child: posts.isEmpty
              ? const Center(child: Text('No broadcasts posted yet', style: TextStyle(color: AppColors.muted)))
              : ListView.builder(
                  padding: const EdgeInsets.all(14),
                  itemCount: posts.length,
                  itemBuilder: (_, i) {
                    final p = posts[i];
                    final img = (p['image_data'] ?? '').toString();
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.border)),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        if (img.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.memory(base64Decode(img.split(',').last), fit: BoxFit.cover)),
                          ),
                        if ((p['text'] ?? '').toString().isNotEmpty) Text(p['text'], style: const TextStyle(fontSize: 15, height: 1.4)),
                      ]),
                    );
                  },
                ),
        ),
        if (isOwner)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: _ctrl,
                  decoration: InputDecoration(
                    hintText: 'Broadcast update...',
                    filled: true,
                    fillColor: AppColors.surface,
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.photo_outlined, color: AppColors.muted),
                      onPressed: () async {
                        final f = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 55, maxWidth: 700);
                        if (f != null) _post(img: 'data:image/jpeg;base64,${base64Encode(await f.readAsBytes())}');
                      },
                    ),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(26), borderSide: BorderSide.none),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              CircleAvatar(radius: 24, backgroundColor: AppColors.mint, child: IconButton(icon: const Icon(Icons.send_rounded, color: Color(0xFF04140E)), onPressed: () => _post())),
            ]),
          ),
      ]),
    );
  }
}

class StoryViewerScreen extends StatefulWidget {
  final Map<String, dynamic> story;
  const StoryViewerScreen({super.key, required this.story});
  @override
  State<StoryViewerScreen> createState() => _StoryViewerScreenState();
}

class _StoryViewerScreenState extends State<StoryViewerScreen> with SingleTickerProviderStateMixin {
  late AnimationController _anim;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(vsync: this, duration: const Duration(seconds: 5))..forward();
    _anim.addStatusListener((s) { if (s == AnimationStatus.completed && mounted) Navigator.pop(context); });
  }

  @override
  void dispose() { _anim.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final img = (widget.story['image_data'] ?? '').toString();
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Column(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(children: [
                AnimatedBuilder(
                  animation: _anim,
                  builder: (_, __) => LinearProgressIndicator(value: _anim.value, color: AppColors.mint, backgroundColor: Colors.white24),
                ),
                const SizedBox(height: 12),
                Row(children: [
                  PulseAvatar(avatarBase64: widget.story['user_avatar'], name: widget.story['user_name'] ?? 'U', radius: 18),
                  const SizedBox(width: 10),
                  Text(widget.story['user_name'] ?? '', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ]),
              ]),
            ),
            if (img.isNotEmpty) Expanded(child: Image.memory(base64Decode(img.split(',').last), fit: BoxFit.contain))
            else Expanded(child: Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(widget.story['text'] ?? '', textAlign: TextAlign.center, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold))))),
            if (img.isNotEmpty && (widget.story['text'] ?? '').toString().isNotEmpty)
              Padding(padding: const EdgeInsets.all(18), child: Text(widget.story['text'], style: const TextStyle(fontSize: 16))),
          ]),
        ),
      ),
    );
  }
}

class SettingsScreen extends StatefulWidget {
  final Map<String, dynamic> user;
  final Function(Map<String, dynamic>) onUpdate;
  const SettingsScreen({super.key, required this.user, required this.onUpdate});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late Map<String, dynamic> u;
  final _picker = ImagePicker();
  String _pin = '';

  @override
  void initState() {
    super.initState();
    u = Map.from(widget.user);
    SharedPreferences.getInstance().then((p) { if (mounted) setState(() => _pin = p.getString('app_pin') ?? ''); });
  }

  Future<void> _changeDp() async {
    final f = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 55, maxWidth: 320);
    if (f == null) return;
    final b64 = 'data:image/jpeg;base64,${base64Encode(await f.readAsBytes())}';
    final d = await ApiService.post('/api/profile', {'phone': u['phone'], 'name': u['name'], 'about': u['about'] ?? '', 'avatar': b64});
    if (d['success'] == true) {
      u = Map<String, dynamic>.from(d['user']);
      (await SharedPreferences.getInstance()).setString('user_json', jsonEncode(u));
      if (mounted) setState(() {});
      widget.onUpdate(u);
    }
  }

  void _editProfile() {
    final nC = TextEditingController(text: u['name']);
    final aC = TextEditingController(text: u['about'] ?? '');
    showDialog(context: context, builder: (_) => AlertDialog(
      backgroundColor: AppColors.surface,
      title: const Text('Edit Profile'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: nC, decoration: const InputDecoration(labelText: 'Name')),
        const SizedBox(height: 10),
        TextField(controller: aC, decoration: const InputDecoration(labelText: 'About')),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.mint, foregroundColor: Colors.black),
          onPressed: () async {
            final d = await ApiService.post('/api/profile', {'phone': u['phone'], 'name': nC.text.trim(), 'about': aC.text.trim()});
            if (d['success'] == true) {
              u = Map<String, dynamic>.from(d['user']);
              (await SharedPreferences.getInstance()).setString('user_json', jsonEncode(u));
              if (mounted) { setState(() {}); Navigator.pop(context); }
              widget.onUpdate(u);
            }
          },
          child: const Text('Save'),
        ),
      ],
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings', style: TextStyle(fontWeight: FontWeight.w700))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.border)),
          child: Row(children: [
            GestureDetector(onTap: _changeDp, child: PulseAvatar(avatarBase64: u['avatar'], name: u['name'], radius: 34, hasRing: true)),
            const SizedBox(width: 16),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(u['name'], style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
              Text(u['phone'], style: const TextStyle(color: AppColors.muted, fontSize: 13.5)),
              const SizedBox(height: 4),
              Text(u['about'] ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.mint, fontSize: 12.5)),
            ])),
            IconButton(icon: const Icon(Icons.edit_outlined, color: AppColors.mint), onPressed: _editProfile),
          ]),
        ),
        const SizedBox(height: 16),
        _tile(Icons.photo_camera_outlined, 'Change Profile Photo', 'Pick directly from gallery', _changeDp),
        _tile(Icons.lock_outline_rounded, 'App PIN Lock', _pin.isEmpty ? 'Disabled • Tap to set 4-digit PIN' : 'Active • Tap to change/remove', () {
          final pc = TextEditingController();
          showDialog(context: context, builder: (_) => AlertDialog(
            backgroundColor: AppColors.surface,
            title: const Text('4-Digit Security PIN'),
            content: TextField(controller: pc, keyboardType: TextInputType.number, maxLength: 4, decoration: const InputDecoration(hintText: 'Leave blank to disable')),
            actions: [
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.mint, foregroundColor: Colors.black),
                onPressed: () async {
                  final p = await SharedPreferences.getInstance();
                  if (pc.text.trim().isEmpty) await p.remove('app_pin');
                  else await p.setString('app_pin', pc.text.trim());
                  if (mounted) { setState(() => _pin = pc.text.trim()); Navigator.pop(context); }
                },
                child: const Text('Save'),
              ),
            ],
          ));
        }),
        _tile(Icons.logout_rounded, 'Logout', 'Sign out from this device', () async {
          (await SharedPreferences.getInstance()).remove('user_json');
          if (mounted) Navigator.pushAndRemoveUntil(context, slideRoute(const AuthScreen()), (_) => false);
        }, danger: true),
      ]),
    );
  }

  Widget _tile(IconData ico, String t, String sub, VoidCallback onTap, {bool danger = false}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
      child: ListTile(
        leading: Icon(ico, color: danger ? AppColors.danger : AppColors.mint),
        title: Text(t, style: TextStyle(fontWeight: FontWeight.w600, color: danger ? AppColors.danger : AppColors.text)),
        subtitle: Text(sub, style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
        onTap: onTap,
      ),
    );
  }
}
