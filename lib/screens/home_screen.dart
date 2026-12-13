import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import 'auth_screen.dart';
import 'chat_screen.dart';
import 'community_screens.dart';

class HomeScreen extends StatefulWidget {
  final Map<String, dynamic> user;
  const HomeScreen({super.key, required this.user});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;
  String _filter = 'all', _q = '';
  late Map<String, dynamic> me;
  List chats = [], groups = [], channels = [], statuses = [], calls = [];
  int _lastBroadcastId = 0;
  Timer? _sync;
  final _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    me = Map<String, dynamic>.from(widget.user);
    _connectRealtime();
    _refreshAll();
    _sync = Timer.periodic(const Duration(seconds: 5), (_) => _pollExtras());
  }

  @override
  void dispose() {
    _sync?.cancel();
    super.dispose();
  }

  void _connectRealtime() {
    ApiService.connectSocket(
      me['phone'],
      onNewMessage: (_) => _refreshAll(),
      onSeen: (_) => _refreshAll(),
      onUsersUpdated: () => _refreshAll(),
      onBroadcast: (b) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          backgroundColor: AppColors.mint,
          duration: const Duration(seconds: 5),
          content: Text('${b['title']}: ${b['body']}', style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w800)),
        ));
      },
      onBanned: () async {
        (await SharedPreferences.getInstance()).remove('user_json');
        if (!mounted) return;
        Navigator.pushAndRemoveUntil(context, slideRoute(const AuthScreen()), (_) => false);
      },
    );
  }

  Future<void> _pollExtras() async {
    await _refreshAll();
    try {
      final d = await ApiService.get('/api/check-events?phone=${Uri.encodeComponent(me['phone'])}');
      if (d['latestBroadcast'] != null) {
        final b = d['latestBroadcast'];
        if (b['id'] > _lastBroadcastId) {
          if (_lastBroadcastId != 0 && mounted) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              backgroundColor: AppColors.mint,
              content: Text('${b['title']}: ${b['body']}', style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
            ));
          }
          _lastBroadcastId = b['id'];
        }
      }
    } catch (_) {}
  }

  Future<void> _refreshAll() async {
    try {
      final r = await Future.wait([
        ApiService.get('/api/chats-summary?me=${Uri.encodeComponent(me['phone'])}'),
        ApiService.get('/api/groups'),
        ApiService.get('/api/channels'),
        ApiService.get('/api/statuses'),
        ApiService.get('/api/calls?me=${Uri.encodeComponent(me['phone'])}'),
      ]);
      if (!mounted) return;
      setState(() {
        chats = r[0];
        groups = r[1];
        channels = r[2];
        statuses = r[3];
        calls = r[4];
      });
    } catch (_) {}
  }

  Future<void> _pickStory() async {
    final f = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 55, maxWidth: 700);
    if (f == null) return;
    final b64 = base64Encode(await f.readAsBytes());
    final capC = TextEditingController();
    if (!mounted) return;
    Navigator.push(context, slideRoute(Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(backgroundColor: Colors.black, title: const Text('New Story')),
      body: Column(children: [
        Expanded(child: Center(child: Image.memory(base64Decode(b64)))),
        Padding(
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            Expanded(child: TextField(controller: capC, decoration: InputDecoration(hintText: 'Add caption...', filled: true, fillColor: AppColors.surface, border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none)))),
            const SizedBox(width: 8),
            FloatingActionButton(mini: true, backgroundColor: AppColors.mint, child: const Icon(Icons.send_rounded, color: Colors.black), onPressed: () async {
              await ApiService.post('/api/statuses', {'phone': me['phone'], 'text': capC.text.trim(), 'image_data': 'data:image/jpeg;base64,$b64'});
              if (mounted) Navigator.pop(context);
              _refreshAll();
            }),
          ]),
        ),
      ]),
    )));
  }

  void _newGroup() {
    final c = TextEditingController();
    showDialog(context: context, builder: (_) => AlertDialog(
      backgroundColor: AppColors.surface,
      title: const Text('Create New Group'),
      content: TextField(controller: c, decoration: const InputDecoration(hintText: 'Group Name')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.mint, foregroundColor: Colors.black),
          onPressed: () async {
            if (c.text.trim().isEmpty) return;
            await ApiService.post('/api/groups', {'name': c.text.trim(), 'created_by': me['phone'], 'members': chats.map((u) => u['phone']).toList()});
            if (mounted) Navigator.pop(context);
            _refreshAll();
          },
          child: const Text('Create'),
        ),
      ],
    ));
  }

  void _newChannel() {
    final nC = TextEditingController(), dC = TextEditingController();
    showDialog(context: context, builder: (_) => AlertDialog(
      backgroundColor: AppColors.surface,
      title: const Text('Create Channel'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: nC, decoration: const InputDecoration(hintText: 'Channel Name')),
        const SizedBox(height: 10),
        TextField(controller: dC, decoration: const InputDecoration(hintText: 'Description')),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.mint, foregroundColor: Colors.black),
          onPressed: () async {
            if (nC.text.trim().isEmpty) return;
            await ApiService.post('/api/channels', {'name': nC.text.trim(), 'description': dC.text.trim(), 'owner_phone': me['phone']});
            if (mounted) Navigator.pop(context);
            _refreshAll();
          },
          child: const Text('Create'),
        ),
      ],
    ));
  }

  @override
  Widget build(BuildContext context) {
    final unread = chats.where((c) => (c['unread'] ?? 0) > 0).length;
    final filtered = chats.where((c) => (_filter == 'unread' ? (c['unread'] ?? 0) > 0 : true) && c['name'].toString().toLowerCase().contains(_q.toLowerCase())).toList();

    return Scaffold(
      appBar: AppBar(
        title: ShaderMask(
          shaderCallback: (b) => const LinearGradient(colors: [AppColors.mint, AppColors.cyan]).createShader(b),
          child: Text(['PulseChat', 'Stories', 'Channels', 'Calls'][_tab], style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w800, color: Colors.white)),
        ),
        actions: [
          IconButton(icon: const Icon(Icons.camera_alt_outlined), onPressed: _pickStory),
          PopupMenuButton<String>(
            color: AppColors.surface2,
            onSelected: (v) async {
              if (v == 'grp') _newGroup();
              if (v == 'chn') _newChannel();
              if (v == 'set') {
                await Navigator.push(context, slideRoute(SettingsScreen(user: me, onUpdate: (u) => setState(() => me = u))));
                _refreshAll();
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'grp', child: Text('New Group')),
              PopupMenuItem(value: 'chn', child: Text('New Channel')),
              PopupMenuItem(value: 'set', child: Text('Settings')),
            ],
          ),
        ],
      ),
      body: [
        // TAB 1: CHATS + STORIES CAROUSEL + GROUPS
        Column(children: [
          SizedBox(
            height: 88,
            child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 14), children: [
              GestureDetector(
                onTap: _pickStory,
                child: Padding(
                  padding: const EdgeInsets.only(right: 14),
                  child: Column(children: [
                    Stack(children: [
                      PulseAvatar(avatarBase64: me['avatar'], name: me['name'], radius: 27),
                      Positioned(right: 0, bottom: 0, child: Container(padding: const EdgeInsets.all(2), decoration: const BoxDecoration(color: AppColors.mint, shape: BoxShape.circle), child: const Icon(Icons.add, size: 15, color: Colors.black))),
                    ]),
                    const SizedBox(height: 5),
                    const Text('Your Story', style: TextStyle(fontSize: 11.5, color: AppColors.muted)),
                  ]),
                ),
              ),
              ...statuses.map((s) => GestureDetector(
                onTap: () => Navigator.push(context, slideRoute(StoryViewerScreen(story: s))),
                child: Padding(
                  padding: const EdgeInsets.only(right: 14),
                  child: Column(children: [
                    PulseAvatar(avatarBase64: s['user_avatar'], name: s['user_name'] ?? 'U', radius: 26, hasRing: true),
                    const SizedBox(height: 5),
                    SizedBox(width: 60, child: Text(s['user_name'] ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11.5))),
                  ]),
                ),
              )),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 2, 14, 10),
            child: TextField(
              onChanged: (v) => setState(() => _q = v),
              decoration: InputDecoration(
                hintText: 'Search messages or people...',
                hintStyle: const TextStyle(color: AppColors.muted, fontSize: 14),
                prefixIcon: const Icon(Icons.search_rounded, color: AppColors.muted),
                filled: true,
                fillColor: AppColors.surface,
                contentPadding: EdgeInsets.zero,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(children: [
              _chip('All', 'all'),
              const SizedBox(width: 8),
              _chip(unread > 0 ? 'Unread $unread' : 'Unread', 'unread'),
              const SizedBox(width: 8),
              _chip('Groups (${groups.length})', 'groups'),
            ]),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _filter == 'groups'
                ? ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: groups.length,
                    itemBuilder: (_, i) {
                      final g = groups[i];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.border)),
                        child: ListTile(
                          leading: const CircleAvatar(backgroundColor: Color(0xFF0D3B2E), child: Icon(Icons.groups_rounded, color: AppColors.mint)),
                          title: Text(g['name'], style: const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text('${(g['members'] as List).length} members', style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                          onTap: () => Navigator.push(context, slideRoute(GroupChatScreen(group: g, me: me))),
                        ),
                      );
                    },
                  )
                : (filtered.isEmpty
                    ? const Center(child: Text('No contacts yet. Register another account to chat!', style: TextStyle(color: AppColors.muted)))
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        itemCount: filtered.length,
                        itemBuilder: (_, i) {
                          final u = filtered[i];
                          final last = u['lastMsg'];
                          final un = u['unread'] ?? 0;
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.border)),
                            child: ListTile(
                              leading: PulseAvatar(avatarBase64: u['avatar'], name: u['name'], radius: 24, isOnline: u['online'] == true),
                              title: Text(u['name'], style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5)),
                              subtitle: Row(children: [
                                if (last != null && last['sender'] == me['phone']) ...[
                                  Icon(Icons.done_all, size: 15, color: last['seen'] == 1 ? AppColors.blueTick : AppColors.muted),
                                  const SizedBox(width: 4),
                                ],
                                Expanded(child: Text(last != null ? (last['msg_type'] == 'image' ? 'Photo' : (last['msg_type'] == 'audio' ? 'Voice Note' : last['text'])) : (u['about'] ?? u['phone']), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.muted, fontSize: 13.5))),
                              ]),
                              trailing: un > 0 ? Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3), decoration: BoxDecoration(color: AppColors.mint, borderRadius: BorderRadius.circular(12)), child: Text('$un', style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w800, fontSize: 12))) : null,
                              onTap: () => Navigator.push(context, slideRoute(ChatScreen(me: me, peer: u))).then((_) => _refreshAll()),
                            ),
                          );
                        },
                      )),
          ),
        ]),
        // TAB 2: STORIES
        ListView(padding: const EdgeInsets.all(14), children: [
          Container(
            decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.border)),
            child: ListTile(
              leading: PulseAvatar(avatarBase64: me['avatar'], name: me['name'], radius: 25),
              title: const Text('Add Photo Story', style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: const Text('Opens gallery directly', style: TextStyle(color: AppColors.muted)),
              trailing: const Icon(Icons.add_a_photo_rounded, color: AppColors.mint),
              onTap: _pickStory,
            ),
          ),
          const SizedBox(height: 14),
          ...statuses.map((s) => Container(
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
            child: ListTile(
              leading: PulseAvatar(avatarBase64: s['user_avatar'], name: s['user_name'] ?? 'U', radius: 23, hasRing: true),
              title: Text(s['user_name'] ?? '', style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(s['text'] ?? 'Photo story', style: const TextStyle(color: AppColors.muted)),
              onTap: () => Navigator.push(context, slideRoute(StoryViewerScreen(story: s))),
            ),
          )),
        ]),
        // TAB 3: CHANNELS
        ListView(padding: const EdgeInsets.all(14), children: [
          SizedBox(
            height: 48,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.mint, foregroundColor: Colors.black, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Create New Channel', style: TextStyle(fontWeight: FontWeight.w800)),
              onPressed: _newChannel,
            ),
          ),
          const SizedBox(height: 14),
          ...channels.map((c) {
            final fol = (c['followers'] as List).contains(me['phone']);
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.border)),
              child: ListTile(
                leading: const CircleAvatar(backgroundColor: Color(0xFF0D3B2E), child: Icon(Icons.campaign_rounded, color: AppColors.mint)),
                title: Row(children: [
                  Flexible(child: Text(c['name'], overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700))),
                  if (c['is_verified'] == 1) ...[const SizedBox(width: 5), const Icon(Icons.verified_rounded, color: AppColors.cyan, size: 17)],
                ]),
                subtitle: Text('${(c['followers'] as List).length} followers', style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                trailing: TextButton(
                  onPressed: () async {
                    await ApiService.post('/api/channel-follow', {'channelId': c['id'], 'phone': me['phone']});
                    _refreshAll();
                  },
                  child: Text(fol ? 'Following' : 'Follow', style: TextStyle(color: fol ? AppColors.muted : AppColors.mint, fontWeight: FontWeight.w700)),
                ),
                onTap: () => Navigator.push(context, slideRoute(ChannelScreen(channel: c, me: me))),
              ),
            );
          }),
        ]),
        // TAB 4: CALLS
        calls.isEmpty
            ? const Center(child: Text('No recent calls', style: TextStyle(color: AppColors.muted)))
            : ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: calls.length,
                itemBuilder: (_, i) {
                  final c = calls[i];
                  final out = c['caller'] == me['phone'];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
                    child: ListTile(
                      leading: CircleAvatar(backgroundColor: AppColors.surface2, child: Icon(out ? Icons.call_made : Icons.call_received, color: AppColors.mint)),
                      title: Text(out ? (c['rec_real'] ?? c['receiver']) : (c['caller_real'] ?? c['caller']), style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text('${c['call_type']} • ${c['status']}', style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                    ),
                  );
                },
              ),
      ][_tab],
      floatingActionButton: _tab == 0
          ? FloatingActionButton(backgroundColor: AppColors.mint, child: const Icon(Icons.group_add_rounded, color: Colors.black), onPressed: _newGroup)
          : null,
      bottomNavigationBar: Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
        decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(24), border: Border.all(color: AppColors.border)),
        child: NavigationBar(
          height: 64,
          backgroundColor: Colors.transparent,
          indicatorColor: const Color(0xFF0D3B2E),
          selectedIndex: _tab,
          onDestinationSelected: (i) => setState(() => _tab = i),
          destinations: [
            NavigationDestination(icon: Badge(isLabelVisible: unread > 0, label: Text('$unread'), backgroundColor: AppColors.mint, textColor: Colors.black, child: const Icon(Icons.chat_bubble_outline)), selectedIcon: const Icon(Icons.chat_bubble, color: AppColors.mint), label: 'Chats'),
            const NavigationDestination(icon: Icon(Icons.auto_awesome_outlined), selectedIcon: Icon(Icons.auto_awesome, color: AppColors.mint), label: 'Stories'),
            const NavigationDestination(icon: Icon(Icons.campaign_outlined), selectedIcon: Icon(Icons.campaign, color: AppColors.mint), label: 'Channels'),
            const NavigationDestination(icon: Icon(Icons.call_outlined), selectedIcon: Icon(Icons.call, color: AppColors.mint), label: 'Calls'),
          ],
        ),
      ),
    );
  }

  Widget _chip(String l, String k) {
    final a = _filter == k;
    return GestureDetector(
      onTap: () => setState(() => _filter = k),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 7),
        decoration: BoxDecoration(color: a ? AppColors.mint : AppColors.surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: a ? AppColors.mint : AppColors.border)),
        child: Text(l, style: TextStyle(color: a ? const Color(0xFF04140E) : AppColors.muted, fontWeight: FontWeight.w700, fontSize: 13)),
      ),
    );
  }
}
