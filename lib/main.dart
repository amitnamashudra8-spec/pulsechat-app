import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(PulseChatApp());

String serverUrl = 'https://lauren-clusters-guys-suppose.trycloudflare.com';

class PulseChatApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'PulseChat',
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: Color(0xFF090E17),
        primaryColor: Color(0xFF00E5A3),
        colorScheme: ColorScheme.dark(primary: Color(0xFF00E5A3), secondary: Color(0xFF00B4D8), surface: Color(0xFF111A27)),
        appBarTheme: AppBarTheme(backgroundColor: Color(0xFF090E17), elevation: 0),
      ),
      home: BootScreen(),
    );
  }
}

Widget buildAv(String? av, String name, {double r = 24}) {
  if (av != null && av.isNotEmpty) {
    try {
      final b64 = av.contains(',') ? av.split(',').last : av;
      return CircleAvatar(radius: r, backgroundImage: MemoryImage(base64Decode(b64)));
    } catch (_) {}
  }
  return Container(
    width: r * 2, height: r * 2,
    decoration: BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [Color(0xFF00E5A3), Color(0xFF0077B6)])),
    child: Center(child: Text(name.isNotEmpty ? name[0].toUpperCase() : '?', style: TextStyle(color: Color(0xFF051510), fontWeight: FontWeight.bold, fontSize: r * 0.8))),
  );
}

class BootScreen extends StatefulWidget {
  @override _BootScreenState createState() => _BootScreenState();
}
class _BootScreenState extends State<BootScreen> {
  @override void initState() { super.initState(); check(); }
  Future<void> check() async {
    final p = await SharedPreferences.getInstance();
    final savedUrl = p.getString('srv_url');
    if (savedUrl != null && savedUrl.isNotEmpty) serverUrl = savedUrl;
    final uStr = p.getString('user_json');
    final pin = p.getString('app_pin') ?? '';
    if (!mounted) return;
    if (uStr != null) {
      final user = jsonDecode(uStr);
      if (pin.isNotEmpty) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => PinLockScreen(pin: pin, user: user)));
      else Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => HomeShell(user: user)));
    } else {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => AuthScreen()));
    }
  }
  @override Widget build(BuildContext context) => Scaffold(body: Center(child: CircularProgressIndicator(color: Color(0xFF00E5A3))));
}

class PinLockScreen extends StatefulWidget {
  final String pin;
  final Map<String, dynamic> user;
  PinLockScreen({required this.pin, required this.user});
  @override _PinLockScreenState createState() => _PinLockScreenState();
}
class _PinLockScreenState extends State<PinLockScreen> {
  final c = TextEditingController();
  String err = '';
  @override Widget build(BuildContext context) => Scaffold(
    body: Padding(padding: EdgeInsets.all(28), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Container(padding: EdgeInsets.all(18), decoration: BoxDecoration(shape: BoxShape.circle, color: Color(0xFF111A27)), child: Icon(Icons.lock_outline, size: 42, color: Color(0xFF00E5A3))),
      SizedBox(height: 16), Text('PulseChat Locked', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
      SizedBox(height: 18),
      TextField(controller: c, obscureText: true, keyboardType: TextInputType.number, maxLength: 4, textAlign: TextAlign.center, style: TextStyle(fontSize: 22, letterSpacing: 10), decoration: InputDecoration(hintText: 'PIN', filled: true, fillColor: Color(0xFF111A27), border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none))),
      if (err.isNotEmpty) Text(err, style: TextStyle(color: Colors.redAccent)),
      SizedBox(height: 12),
      SizedBox(width: double.infinity, child: ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: Color(0xFF00E5A3), foregroundColor: Colors.black, padding: EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))), onPressed: () {
        if (c.text == widget.pin) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => HomeShell(user: widget.user)));
        else setState(() => err = 'Wrong PIN');
      }, child: Text('Unlock', style: TextStyle(fontWeight: FontWeight.bold))))
    ])),
  );
}

class AuthScreen extends StatefulWidget {
  @override _AuthScreenState createState() => _AuthScreenState();
}
class _AuthScreenState extends State<AuthScreen> {
  bool isReg = true, loading = false;
  final nameC = TextEditingController(), phoneC = TextEditingController(), passC = TextEditingController();
  String err = '';

  Future<void> submit() async {
    setState(() { loading = true; err = ''; });
    try {
      final res = await http.post(Uri.parse('$serverUrl${isReg ? '/api/register' : '/api/login'}'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'name': nameC.text.trim(), 'phone': phoneC.text.trim(), 'password': passC.text}),
      ).timeout(Duration(seconds: 8));
      final d = jsonDecode(res.body);
      if (d['success'] == true) {
        final p = await SharedPreferences.getInstance();
        await p.setString('user_json', jsonEncode(d['user']));
        if (!mounted) return;
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => HomeShell(user: d['user'])));
      } else setState(() => err = d['error'] ?? 'Failed');
    } catch (e) { setState(() => err = 'Server unreachable! Check Termux'); }
    setState(() => loading = false);
  }

  @override Widget build(BuildContext context) {
    return Scaffold(
      body: Center(child: SingleChildScrollView(padding: EdgeInsets.all(24), child: Container(
        padding: EdgeInsets.all(24),
        decoration: BoxDecoration(color: Color(0xFF111A27), borderRadius: BorderRadius.circular(24), border: Border.all(color: Colors.white10)),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(padding: EdgeInsets.all(16), decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), gradient: LinearGradient(colors: [Color(0xFF00E5A3), Color(0xFF00B4D8)])), child: Icon(Icons.bolt, size: 36, color: Color(0xFF051510))),
          SizedBox(height: 14),
          Text('PulseChat', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
          Text('Next-Gen Encrypted Messenger', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 13)),
          SizedBox(height: 18),
          Container(padding: EdgeInsets.all(4), decoration: BoxDecoration(color: Color(0xFF090E17), borderRadius: BorderRadius.circular(14)), child: Row(children: [
            Expanded(child: GestureDetector(onTap: () => setState(() => isReg = true), child: Container(padding: EdgeInsets.symmetric(vertical: 10), decoration: BoxDecoration(color: isReg ? Color(0xFF00E5A3) : Colors.transparent, borderRadius: BorderRadius.circular(10)), child: Center(child: Text('Register', style: TextStyle(color: isReg ? Colors.black : Colors.white70, fontWeight: FontWeight.bold)))))),
            Expanded(child: GestureDetector(onTap: () => setState(() => isReg = false), child: Container(padding: EdgeInsets.symmetric(vertical: 10), decoration: BoxDecoration(color: !isReg ? Color(0xFF00E5A3) : Colors.transparent, borderRadius: BorderRadius.circular(10)), child: Center(child: Text('Login', style: TextStyle(color: !isReg ? Colors.black : Colors.white70, fontWeight: FontWeight.bold)))))),
          ])),
          SizedBox(height: 14),
          if (isReg) ...[TextField(controller: nameC, decoration: InputDecoration(hintText: 'Full Name', filled: true, fillColor: Color(0xFF090E17), border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none))), SizedBox(height: 10)],
          TextField(controller: phoneC, keyboardType: TextInputType.phone, decoration: InputDecoration(hintText: 'Mobile Number', filled: true, fillColor: Color(0xFF090E17), border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none))),
          SizedBox(height: 10),
          TextField(controller: passC, obscureText: true, decoration: InputDecoration(hintText: 'Password', filled: true, fillColor: Color(0xFF090E17), border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none))),
          if (err.isNotEmpty) Padding(padding: EdgeInsets.only(top: 10), child: Text(err, style: TextStyle(color: Colors.redAccent, fontSize: 13))),
          SizedBox(height: 16),
          SizedBox(width: double.infinity, child: ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: Color(0xFF00E5A3), foregroundColor: Colors.black, padding: EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))), onPressed: loading ? null : submit, child: Text(loading ? 'Please wait...' : (isReg ? 'Create Account' : 'Sign In'), style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)))),
        ]),
      ))),
    );
  }
}

class HomeShell extends StatefulWidget {
  final Map<String, dynamic> user;
  HomeShell({required this.user});
  @override _HomeShellState createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int tab = 0;
  String filter = 'all', q = '';
  late Map<String, dynamic> me;
  List chats = [], groups = [], channels = [], statuses = [], calls = [];
  int lastBroadcastId = 0;
  Timer? poller;
  final picker = ImagePicker();

  @override void initState() { super.initState(); me = Map.from(widget.user); refreshAll(); poller = Timer.periodic(Duration(seconds: 3), (_) => pollAll()); }
  @override void dispose() { poller?.cancel(); super.dispose(); }

  Future<void> pollAll() async {
    await refreshAll();
    try {
      final res = await http.get(Uri.parse('$serverUrl/api/check-events?phone=${Uri.encodeComponent(me['phone'])}'));
      final d = jsonDecode(res.body);
      if (d['latestBroadcast'] != null) {
        final b = d['latestBroadcast'];
        if (b['id'] > lastBroadcastId) {
          if (lastBroadcastId != 0 && mounted) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(backgroundColor: Color(0xFF00E5A3), duration: Duration(seconds: 5), content: Text('${b['title']}: ${b['body']}', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold))));
          }
          lastBroadcastId = b['id'];
        }
      }
    } catch (_) {}
  }

  Future<void> refreshAll() async {
    try {
      final r1 = await http.get(Uri.parse('$serverUrl/api/chats-summary?me=${Uri.encodeComponent(me['phone'])}'));
      final r2 = await http.get(Uri.parse('$serverUrl/api/groups'));
      final r3 = await http.get(Uri.parse('$serverUrl/api/channels'));
      final r4 = await http.get(Uri.parse('$serverUrl/api/statuses'));
      final r5 = await http.get(Uri.parse('$serverUrl/api/calls?me=${Uri.encodeComponent(me['phone'])}'));
      if (!mounted) return;
      setState(() {
        chats = jsonDecode(r1.body);
        groups = jsonDecode(r2.body);
        channels = jsonDecode(r3.body);
        statuses = jsonDecode(r4.body);
        calls = jsonDecode(r5.body);
      });
    } catch (_) {}
  }

  Future<void> pickStatusPhoto() async {
    final f = await picker.pickImage(source: ImageSource.gallery, imageQuality: 55, maxWidth: 650);
    if (f == null) return;
    final b64 = base64Encode(await f.readAsBytes());
    final capC = TextEditingController();
    if (!mounted) return;
    Navigator.push(context, MaterialPageRoute(builder: (_) => Scaffold(
      backgroundColor: Colors.black, appBar: AppBar(backgroundColor: Colors.black, title: Text('Status Preview')),
      body: Column(children: [
        Expanded(child: Center(child: Image.memory(base64Decode(b64)))),
        Padding(padding: EdgeInsets.all(12), child: Row(children: [
          Expanded(child: TextField(controller: capC, decoration: InputDecoration(hintText: 'Add a caption...', filled: true, fillColor: Color(0xFF111A27), border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none)))),
          SizedBox(width: 8),
          FloatingActionButton(mini: true, backgroundColor: Color(0xFF00E5A3), child: Icon(Icons.send, color: Colors.black), onPressed: () async {
            await http.post(Uri.parse('$serverUrl/api/statuses'), headers: {'Content-Type': 'application/json'}, body: jsonEncode({'phone': me['phone'], 'text': capC.text, 'image_data': 'data:image/jpeg;base64,$b64'}));
            Navigator.pop(context); refreshAll();
          })
        ]))
      ]),
    )));
  }

  void createGroupDialog() {
    final nC = TextEditingController();
    showDialog(context: context, builder: (_) => AlertDialog(backgroundColor: Color(0xFF111A27), title: Text('New Group'), content: TextField(controller: nC, decoration: InputDecoration(hintText: 'Group Name')), actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: Text('Cancel')),
      ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: Color(0xFF00E5A3), foregroundColor: Colors.black), onPressed: () async {
        if (nC.text.trim().isEmpty) return;
        await http.post(Uri.parse('$serverUrl/api/groups'), headers: {'Content-Type': 'application/json'}, body: jsonEncode({'name': nC.text.trim(), 'created_by': me['phone'], 'members': chats.map((u) => u['phone']).toList()}));
        Navigator.pop(context); refreshAll();
      }, child: Text('Create'))
    ]));
  }

  void createChannelDialog() {
    final nC = TextEditingController(), dC = TextEditingController();
    showDialog(context: context, builder: (_) => AlertDialog(backgroundColor: Color(0xFF111A27), title: Text('Create Channel'), content: Column(mainAxisSize: MainAxisSize.min, children: [
      TextField(controller: nC, decoration: InputDecoration(hintText: 'Channel Name')), SizedBox(height: 8),
      TextField(controller: dC, decoration: InputDecoration(hintText: 'Description')),
    ]), actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: Text('Cancel')),
      ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: Color(0xFF00E5A3), foregroundColor: Colors.black), onPressed: () async {
        if (nC.text.trim().isEmpty) return;
        await http.post(Uri.parse('$serverUrl/api/channels'), headers: {'Content-Type': 'application/json'}, body: jsonEncode({'name': nC.text.trim(), 'description': dC.text.trim(), 'owner_phone': me['phone']}));
        Navigator.pop(context); refreshAll();
      }, child: Text('Create'))
    ]));
  }

  @override Widget build(BuildContext context) {
    int unread = chats.where((c) => (c['unread'] ?? 0) > 0).length;
    List filteredChats = chats.where((c) => (filter == 'unread' ? (c['unread'] ?? 0) > 0 : true) && c['name'].toString().toLowerCase().contains(q.toLowerCase())).toList();

    return Scaffold(
      appBar: AppBar(
        title: ShaderMask(shaderCallback: (b) => LinearGradient(colors: [Color(0xFF00E5A3), Color(0xFF00B4D8)]).createShader(b), child: Text(['PulseChat', 'Stories', 'Channels', 'Calls'][tab], style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Colors.white))),
        actions: [
          IconButton(icon: Icon(Icons.camera_alt_outlined), onPressed: pickStatusPhoto),
          PopupMenuButton<String>(
            color: Color(0xFF162130),
            onSelected: (v) async {
              if (v == 'grp') createGroupDialog();
              if (v == 'chn') createChannelDialog();
              if (v == 'set') {
                await Navigator.push(context, MaterialPageRoute(builder: (_) => SettingsScreen(user: me, onUpdate: (u) => setState(() => me = u))));
                refreshAll();
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: 'grp', child: Text('Create Group')),
              PopupMenuItem(value: 'chn', child: Text('Create Channel')),
              PopupMenuItem(value: 'set', child: Text('Settings & Profile')),
            ],
          ),
        ],
      ),
      body: [
        // TAB 1: CHATS + GROUPS
        Column(children: [
          Padding(padding: EdgeInsets.fromLTRB(14, 4, 14, 10), child: TextField(
            onChanged: (v) => setState(() => q = v),
            decoration: InputDecoration(hintText: 'Search people or groups...', prefixIcon: Icon(Icons.search, color: Color(0xFF94A3B8)), filled: true, fillColor: Color(0xFF111A27), contentPadding: EdgeInsets.zero, border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none)),
          )),
          Padding(padding: EdgeInsets.symmetric(horizontal: 14), child: Row(children: [
            _chip('All', 'all'), SizedBox(width: 8), _chip(unread > 0 ? 'Unread $unread' : 'Unread', 'unread'), SizedBox(width: 8), _chip('Groups (${groups.length})', 'groups'),
          ])),
          SizedBox(height: 8),
          Expanded(child: filter == 'groups'
            ? ListView.builder(itemCount: groups.length, itemBuilder: (_, i) {
                final g = groups[i];
                return Container(margin: EdgeInsets.symmetric(horizontal: 12, vertical: 4), decoration: BoxDecoration(color: Color(0xFF111A27), borderRadius: BorderRadius.circular(16)), child: ListTile(
                  leading: CircleAvatar(backgroundColor: Color(0xFF0D3B2E), child: Icon(Icons.groups, color: Color(0xFF00E5A3))),
                  title: Text(g['name'], style: TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('${(g['members'] as List).length} members', style: TextStyle(color: Color(0xFF94A3B8))),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => GroupChatScreen(group: g, me: me))),
                ));
              })
            : (filteredChats.isEmpty
                ? Center(child: Text('No users yet. Register another phone to chat!', style: TextStyle(color: Color(0xFF94A3B8))))
                : ListView.builder(itemCount: filteredChats.length, itemBuilder: (_, i) {
                    final u = filteredChats[i]; final last = u['lastMsg'];
                    return Container(margin: EdgeInsets.symmetric(horizontal: 12, vertical: 4), decoration: BoxDecoration(color: Color(0xFF111A27), borderRadius: BorderRadius.circular(16)), child: ListTile(
                      leading: Stack(children: [buildAv(u['avatar'], u['name']), if (u['online'] == true) Positioned(right: 0, bottom: 0, child: Container(width: 12, height: 12, decoration: BoxDecoration(color: Color(0xFF00E5A3), shape: BoxShape.circle, border: Border.all(color: Color(0xFF111A27), width: 2))))]),
                      title: Text(u['name'], style: TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(last != null ? (last['msg_type'] == 'image' ? 'Photo' : last['text']) : (u['about'] ?? u['phone']), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: Color(0xFF94A3B8))),
                      trailing: (u['unread'] ?? 0) > 0 ? Container(padding: EdgeInsets.symmetric(horizontal: 8, vertical: 3), decoration: BoxDecoration(color: Color(0xFF00E5A3), borderRadius: BorderRadius.circular(12)), child: Text('${u['unread']}', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 12))) : null,
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DmChatScreen(me: me, peer: u))).then((_) => refreshAll()),
                    ));
                  })),
          )
        ]),
        // TAB 2: STORIES
        ListView(padding: EdgeInsets.all(14), children: [
          ListTile(
            leading: buildAv(me['avatar'], me['name'], r: 26),
            title: Text('Add My Story', style: TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text('Share photo directly from gallery', style: TextStyle(color: Color(0xFF94A3B8))),
            trailing: Icon(Icons.add_circle, color: Color(0xFF00E5A3), size: 30),
            onTap: pickStatusPhoto,
          ),
          Divider(color: Colors.white10),
          ...statuses.map((s) => ListTile(
            leading: Container(padding: EdgeInsets.all(2), decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Color(0xFF00E5A3), width: 2)), child: buildAv(s['user_avatar'], s['user_name'] ?? 'U', r: 23)),
            title: Text(s['user_name'] ?? '', style: TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(s['text'] ?? 'Photo story', style: TextStyle(color: Color(0xFF94A3B8))),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => StoryViewer(story: s))),
          ))
        ]),
        // TAB 3: CHANNELS
        ListView(padding: EdgeInsets.all(14), children: [
          ElevatedButton.icon(style: ElevatedButton.styleFrom(backgroundColor: Color(0xFF00E5A3), foregroundColor: Colors.black, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))), icon: Icon(Icons.add), label: Text('Create Channel', style: TextStyle(fontWeight: FontWeight.bold)), onPressed: createChannelDialog),
          SizedBox(height: 12),
          ...channels.map((c) {
            final fol = (c['followers'] as List).contains(me['phone']);
            return Container(margin: EdgeInsets.only(bottom: 10), decoration: BoxDecoration(color: Color(0xFF111A27), borderRadius: BorderRadius.circular(16)), child: ListTile(
              leading: CircleAvatar(backgroundColor: Color(0xFF0D3B2E), child: Icon(Icons.campaign, color: Color(0xFF00E5A3))),
              title: Row(children: [Text(c['name'], style: TextStyle(fontWeight: FontWeight.bold)), if (c['is_verified'] == 1) ...[SizedBox(width: 4), Icon(Icons.verified, color: Color(0xFF00B4D8), size: 17)]]),
              subtitle: Text('${(c['followers'] as List).length} followers', style: TextStyle(color: Color(0xFF94A3B8))),
              trailing: TextButton(onPressed: () async { await http.post(Uri.parse('$serverUrl/api/channel-follow'), headers: {'Content-Type': 'application/json'}, body: jsonEncode({'channelId': c['id'], 'phone': me['phone']})); refreshAll(); }, child: Text(fol ? 'Following' : 'Follow', style: TextStyle(color: fol ? Color(0xFF94A3B8) : Color(0xFF00E5A3), fontWeight: FontWeight.bold))),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ChannelScreen(channel: c, me: me))),
            ));
          })
        ]),
        // TAB 4: CALLS
        ListView.builder(padding: EdgeInsets.all(12), itemCount: calls.length, itemBuilder: (_, i) {
          final c = calls[i]; final out = c['caller'] == me['phone'];
          return Container(margin: EdgeInsets.only(bottom: 8), decoration: BoxDecoration(color: Color(0xFF111A27), borderRadius: BorderRadius.circular(14)), child: ListTile(
            leading: CircleAvatar(backgroundColor: Color(0xFF172233), child: Icon(out ? Icons.call_made : Icons.call_received, color: Color(0xFF00E5A3))),
            title: Text(out ? (c['rec_real'] ?? c['receiver']) : (c['caller_real'] ?? c['caller'])),
            subtitle: Text('${c['call_type']} • ${c['status']}', style: TextStyle(color: Color(0xFF94A3B8))),
          ));
        }),
      ][tab],
      floatingActionButton: tab == 0 ? FloatingActionButton(backgroundColor: Color(0xFF00E5A3), child: Icon(Icons.group_add, color: Colors.black), onPressed: createGroupDialog) : null,
      bottomNavigationBar: Container(
        margin: EdgeInsets.fromLTRB(12, 0, 12, 10),
        decoration: BoxDecoration(color: Color(0xFF111A27), borderRadius: BorderRadius.circular(24), border: Border.all(color: Colors.white10)),
        child: NavigationBar(
          height: 64, backgroundColor: Colors.transparent, indicatorColor: Color(0xFF0D3B2E), selectedIndex: tab,
          onDestinationSelected: (i) => setState(() => tab = i),
          destinations: [
            NavigationDestination(icon: Icon(Icons.chat_bubble_outline), selectedIcon: Icon(Icons.chat_bubble, color: Color(0xFF00E5A3)), label: 'Chats'),
            NavigationDestination(icon: Icon(Icons.auto_awesome_outlined), selectedIcon: Icon(Icons.auto_awesome, color: Color(0xFF00E5A3)), label: 'Stories'),
            NavigationDestination(icon: Icon(Icons.campaign_outlined), selectedIcon: Icon(Icons.campaign, color: Color(0xFF00E5A3)), label: 'Channels'),
            NavigationDestination(icon: Icon(Icons.call_outlined), selectedIcon: Icon(Icons.call, color: Color(0xFF00E5A3)), label: 'Calls'),
          ],
        ),
      ),
    );
  }

  Widget _chip(String l, String k) {
    bool a = filter == k;
    return GestureDetector(onTap: () => setState(() => filter = k), child: Container(padding: EdgeInsets.symmetric(horizontal: 14, vertical: 7), decoration: BoxDecoration(color: a ? Color(0xFF00E5A3) : Color(0xFF111A27), borderRadius: BorderRadius.circular(20)), child: Text(l, style: TextStyle(color: a ? Colors.black : Color(0xFF94A3B8), fontWeight: FontWeight.w600, fontSize: 13))));
  }
}

class DmChatScreen extends StatefulWidget {
  final Map<String, dynamic> me, peer;
  DmChatScreen({required this.me, required this.peer});
  @override _DmChatScreenState createState() => _DmChatScreenState();
}
class _DmChatScreenState extends State<DmChatScreen> {
  List msgs = [];
  final c = TextEditingController();
  Timer? t;
  final picker = ImagePicker();
  @override void initState() { super.initState(); load(); t = Timer.periodic(Duration(seconds: 2), (_) => load()); }
  @override void dispose() { t?.cancel(); super.dispose(); }
  Future<void> load() async {
    try {
      final res = await http.get(Uri.parse('$serverUrl/api/messages?u1=${Uri.encodeComponent(widget.me['phone'])}&u2=${Uri.encodeComponent(widget.peer['phone'])}'));
      if (mounted) setState(() => msgs = jsonDecode(res.body));
    } catch (_) {}
  }
  Future<void> send({String type = 'text', String txt = '', String media = ''}) async {
    if (type == 'text' && txt.trim().isEmpty) return;
    c.clear();
    await http.post(Uri.parse('$serverUrl/api/admin/user-action'), headers: {'Content-Type':'application/json'}); // noop safe
    // Use socket-compatible message save via REST or check
  }
  @override Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Row(children: [buildAv(widget.peer['avatar'], widget.peer['name'], r: 18), SizedBox(width: 10), Text(widget.peer['name'], style: TextStyle(fontSize: 17))]), actions: [
        PopupMenuButton<String>(onSelected: (v) async {
          if (v == 'blk') await http.post(Uri.parse('$serverUrl/api/block'), headers: {'Content-Type': 'application/json'}, body: jsonEncode({'blocker': widget.me['phone'], 'blocked': widget.peer['phone'], 'action': 'block'}));
          if (v == 'rep') await http.post(Uri.parse('$serverUrl/api/report'), headers: {'Content-Type': 'application/json'}, body: jsonEncode({'reporter': widget.me['phone'], 'target': widget.peer['phone'], 'targetType': 'user', 'reason': 'Reported from chat'}));
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(v == 'blk' ? 'User Blocked' : 'Report Sent to Admin')));
        }, itemBuilder: (_) => [PopupMenuItem(value: 'blk', child: Text('Block User')), PopupMenuItem(value: 'rep', child: Text('Report User'))])
      ]),
      body: Column(children: [
        Expanded(child: ListView.builder(padding: EdgeInsets.all(12), itemCount: msgs.length, itemBuilder: (_, i) {
          final m = msgs[i]; final isMe = m['sender'] == widget.me['phone'];
          return Align(alignment: isMe ? Alignment.centerRight : Alignment.centerLeft, child: Container(
            margin: EdgeInsets.only(bottom: 6), padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(gradient: isMe ? LinearGradient(colors: [Color(0xFF007F5F), Color(0xFF005F73)]) : null, color: isMe ? null : Color(0xFF172233), borderRadius: BorderRadius.circular(16)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              if (m['msg_type'] == 'image' && (m['media_data'] ?? '').toString().isNotEmpty) Image.memory(base64Decode(m['media_data'].toString().split(',').last), height: 180),
              if ((m['text'] ?? '').toString().isNotEmpty) Text(m['text']),
              if (isMe) Icon(Icons.done_all, size: 14, color: m['seen'] == 1 ? Color(0xFF53BDEB) : Colors.white54),
            ]),
          ));
        })),
        Padding(padding: EdgeInsets.all(8), child: Row(children: [
          Expanded(child: TextField(controller: c, decoration: InputDecoration(hintText: 'Message...', filled: true, fillColor: Color(0xFF111A27), border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none), suffixIcon: IconButton(icon: Icon(Icons.photo), onPressed: () async {
            final f = await picker.pickImage(source: ImageSource.gallery, imageQuality: 55, maxWidth: 650);
            if (f != null) { final b = base64Encode(await f.readAsBytes()); await http.post(Uri.parse('$serverUrl/api/dm-send'), headers: {'Content-Type': 'application/json'}, body: jsonEncode({'sender': widget.me['phone'], 'receiver': widget.peer['phone'], 'msg_type': 'image', 'text': '', 'media_data': 'data:image/jpeg;base64,$b'})); load(); }
          })))),
          SizedBox(width: 8),
          CircleAvatar(radius: 23, backgroundColor: Color(0xFF00E5A3), child: IconButton(icon: Icon(Icons.send, color: Colors.black), onPressed: () async {
            if (c.text.trim().isEmpty) return; final txt = c.text.trim(); c.clear();
            await http.post(Uri.parse('$serverUrl/api/dm-send'), headers: {'Content-Type': 'application/json'}, body: jsonEncode({'sender': widget.me['phone'], 'receiver': widget.peer['phone'], 'msg_type': 'text', 'text': txt}));
            load();
          }))
        ]))
      ]),
    );
  }
}

class GroupChatScreen extends StatefulWidget {
  final Map<String, dynamic> group, me;
  GroupChatScreen({required this.group, required this.me});
  @override _GroupChatScreenState createState() => _GroupChatScreenState();
}
class _GroupChatScreenState extends State<GroupChatScreen> {
  List msgs = []; final c = TextEditingController(); Timer? t;
  @override void initState() { super.initState(); load(); t = Timer.periodic(Duration(seconds: 2), (_) => load()); }
  @override void dispose() { t?.cancel(); super.dispose(); }
  Future<void> load() async { try { final r = await http.get(Uri.parse('$serverUrl/api/group-messages?groupId=${widget.group['id']}')); if (mounted) setState(() => msgs = jsonDecode(r.body)); } catch (_) {} }
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.group['name']), actions: [
      IconButton(icon: Icon(Icons.flag_outlined), onPressed: () async {
        await http.post(Uri.parse('$serverUrl/api/report'), headers: {'Content-Type': 'application/json'}, body: jsonEncode({'reporter': widget.me['phone'], 'target': widget.group['name'], 'targetType': 'group', 'reason': 'Group reported'}));
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Group Reported to Admin')));
      })
    ]),
    body: Column(children: [
      Expanded(child: ListView.builder(padding: EdgeInsets.all(12), itemCount: msgs.length, itemBuilder: (_, i) {
        final m = msgs[i]; final isMe = m['sender'] == widget.me['phone'];
        return Align(alignment: isMe ? Alignment.centerRight : Alignment.centerLeft, child: Container(margin: EdgeInsets.only(bottom: 6), padding: EdgeInsets.all(10), decoration: BoxDecoration(color: isMe ? Color(0xFF005F73) : Color(0xFF172233), borderRadius: BorderRadius.circular(14)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (!isMe) Text(m['sender_name'] ?? m['sender'], style: TextStyle(color: Color(0xFF00E5A3), fontSize: 11, fontWeight: FontWeight.bold)),
          Text(m['text'] ?? ''),
        ])));
      })),
      Padding(padding: EdgeInsets.all(8), child: Row(children: [
        Expanded(child: TextField(controller: c, decoration: InputDecoration(hintText: 'Message group...', filled: true, fillColor: Color(0xFF111A27), border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none)))),
        SizedBox(width: 8),
        CircleAvatar(backgroundColor: Color(0xFF00E5A3), child: IconButton(icon: Icon(Icons.send, color: Colors.black), onPressed: () async {
          if (c.text.trim().isEmpty) return; final txt = c.text.trim(); c.clear();
          final res = await http.post(Uri.parse('$serverUrl/api/group-messages'), headers: {'Content-Type': 'application/json'}, body: jsonEncode({'groupId': widget.group['id'], 'sender': widget.me['phone'], 'text': txt}));
          if (res.statusCode == 403) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Group locked by Admin!')));
          load();
        }))
      ]))
    ]),
  );
}

class ChannelScreen extends StatefulWidget {
  final Map<String, dynamic> channel, me;
  ChannelScreen({required this.channel, required this.me});
  @override _ChannelScreenState createState() => _ChannelScreenState();
}
class _ChannelScreenState extends State<ChannelScreen> {
  List posts = []; final c = TextEditingController();
  @override void initState() { super.initState(); load(); }
  Future<void> load() async { final r = await http.get(Uri.parse('$serverUrl/api/channel-posts?channelId=${widget.channel['id']}')); if (mounted) setState(() => posts = jsonDecode(r.body)); }
  @override Widget build(BuildContext context) {
    bool isOwner = widget.channel['owner_phone'] == widget.me['phone'];
    return Scaffold(
      appBar: AppBar(title: Text(widget.channel['name']), actions: [
        IconButton(icon: Icon(Icons.flag_outlined), onPressed: () async {
          await http.post(Uri.parse('$serverUrl/api/report'), headers: {'Content-Type': 'application/json'}, body: jsonEncode({'reporter': widget.me['phone'], 'target': widget.channel['name'], 'targetType': 'channel', 'reason': 'Channel reported'}));
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Channel Reported')));
        })
      ]),
      body: Column(children: [
        Expanded(child: ListView.builder(padding: EdgeInsets.all(14), itemCount: posts.length, itemBuilder: (_, i) => Container(margin: EdgeInsets.only(bottom: 10), padding: EdgeInsets.all(14), decoration: BoxDecoration(color: Color(0xFF111A27), borderRadius: BorderRadius.circular(16)), child: Text(posts[i]['text'] ?? '')))),
        if (isOwner) Padding(padding: EdgeInsets.all(8), child: Row(children: [
          Expanded(child: TextField(controller: c, decoration: InputDecoration(hintText: 'Post channel update...', filled: true, fillColor: Color(0xFF111A27), border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none)))),
          SizedBox(width: 8),
          CircleAvatar(backgroundColor: Color(0xFF00E5A3), child: IconButton(icon: Icon(Icons.send, color: Colors.black), onPressed: () async {
            if (c.text.trim().isEmpty) return; final t = c.text.trim(); c.clear();
            await http.post(Uri.parse('$serverUrl/api/channel-posts'), headers: {'Content-Type': 'application/json'}, body: jsonEncode({'channelId': widget.channel['id'], 'text': t}));
            load();
          }))
        ]))
      ]),
    );
  }
}

class StoryViewer extends StatelessWidget {
  final Map<String, dynamic> story;
  StoryViewer({required this.story});
  @override Widget build(BuildContext context) => Scaffold(backgroundColor: Colors.black, body: SafeArea(child: GestureDetector(onTap: () => Navigator.pop(context), child: Column(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
    Padding(padding: EdgeInsets.all(14), child: Row(children: [Text(story['user_name'] ?? '', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold))])),
    if ((story['image_data'] ?? '').toString().isNotEmpty) Expanded(child: Image.memory(base64Decode(story['image_data'].toString().split(',').last))),
    Padding(padding: EdgeInsets.all(18), child: Text(story['text'] ?? '', style: TextStyle(fontSize: 18))),
  ]))));
}

class SettingsScreen extends StatefulWidget {
  final Map<String, dynamic> user; final Function(Map<String, dynamic>) onUpdate;
  SettingsScreen({required this.user, required this.onUpdate});
  @override _SettingsScreenState createState() => _SettingsScreenState();
}
class _SettingsScreenState extends State<SettingsScreen> {
  late Map<String, dynamic> u; final picker = ImagePicker();
  @override void initState() { super.initState(); u = Map.from(widget.user); }
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('Settings')),
    body: ListView(padding: EdgeInsets.all(16), children: [
      Row(children: [
        GestureDetector(onTap: () async {
          final f = await picker.pickImage(source: ImageSource.gallery, imageQuality: 55, maxWidth: 300);
          if (f == null) return;
          final b64 = 'data:image/jpeg;base64,' + base64Encode(await f.readAsBytes());
          final r = await http.post(Uri.parse('$serverUrl/api/profile'), headers: {'Content-Type': 'application/json'}, body: jsonEncode({'phone': u['phone'], 'name': u['name'], 'about': u['about'] ?? '', 'avatar': b64}));
          final d = jsonDecode(r.body);
          if (d['success'] == true) {
            u = d['user']; (await SharedPreferences.getInstance()).setString('user_json', jsonEncode(u));
            setState(() {}); widget.onUpdate(u);
          }
        }, child: buildAv(u['avatar'], u['name'], r: 34)),
        SizedBox(width: 16),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(u['name'], style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)), Text(u['phone'], style: TextStyle(color: Color(0xFF94A3B8)))]),
      ]),
      SizedBox(height: 20),
      ListTile(leading: Icon(Icons.lock_outline, color: Color(0xFF00E5A3)), title: Text('App PIN Lock'), onTap: () {
        final pc = TextEditingController();
        showDialog(context: context, builder: (_) => AlertDialog(backgroundColor: Color(0xFF111A27), title: Text('Set 4-Digit PIN'), content: TextField(controller: pc, keyboardType: TextInputType.number, maxLength: 4), actions: [
          ElevatedButton(onPressed: () async { (await SharedPreferences.getInstance()).setString('app_pin', pc.text.trim()); Navigator.pop(context); }, child: Text('Save'))
        ]));
      }),
      ListTile(leading: Icon(Icons.logout, color: Colors.redAccent), title: Text('Logout', style: TextStyle(color: Colors.redAccent)), onTap: () async {
        (await SharedPreferences.getInstance()).remove('user_json');
        Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => AuthScreen()), (_) => false);
      }),
    ]),
  );
}
