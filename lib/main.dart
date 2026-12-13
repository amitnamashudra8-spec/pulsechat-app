import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

void main() => runApp(PulseChatApp());

class PulseChatApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'PulseChat',
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: Color(0xFF0B141A),
        primaryColor: Color(0xFF21C063),
        colorScheme: ColorScheme.dark(primary: Color(0xFF21C063), surface: Color(0xFF202C33)),
        appBarTheme: AppBarTheme(backgroundColor: Color(0xFF0B141A), elevation: 0),
      ),
      home: HomeShell(),
    );
  }
}

class ChatMsg {
  String id, text, time;
  bool me, seen;
  String? imgPath, quote;
  ChatMsg({required this.id, required this.text, required this.time, required this.me, this.seen = false, this.imgPath, this.quote});
}

class ChatThread {
  String name, phone;
  int unread;
  bool fav, group, blocked;
  List<ChatMsg> msgs;
  ChatThread({required this.name, required this.phone, this.unread = 0, this.fav = false, this.group = false, this.blocked = false, required this.msgs});
}

class StatusItem {
  String user, time, text;
  String? imgPath;
  Color bg;
  StatusItem({required this.user, required this.time, this.text = '', this.imgPath, this.bg = const Color(0xFF005C4B)});
}

class HomeShell extends StatefulWidget {
  @override
  _HomeShellState createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int tab = 0;
  String filter = 'all', query = '';
  String myName = 'DXM TRADER', myPhone = '+91 80110 85008', myMood = "I'm feeling...", myDpPath = '', appPin = '';
  bool showPinBanner = true, readReceipts = true;
  final picker = ImagePicker();

  List<StatusItem> myStatuses = [];
  List<StatusItem> friendStatuses = [
    StatusItem(user: 'Biplob Bhai', time: 'Today, 4:28 PM', text: 'Native Flutter build live!'),
    StatusItem(user: 'RITIK', time: 'Today, 2:10 PM', text: 'Smooth 60fps UI', bg: Color(0xFF37474F)),
  ];

  List<ChatThread> chats = [
    ChatThread(name: 'Biplob Bhai', phone: '+91 98765 43210', unread: 1, fav: true, msgs: [
      ChatMsg(id: '1', text: 'Hey! Naya native app kaisa chal raha hai?', time: '4:25 PM', me: false),
      ChatMsg(id: '2', text: '4418', time: '4:28 PM', me: false),
    ]),
    ChatThread(name: 'Priya Verma', phone: '+91 91234 56789', fav: true, msgs: [
      ChatMsg(id: '3', text: 'Design ab 100% original lag raha hai', time: '3:05 PM', me: false),
    ]),
    ChatThread(name: 'ARYAN x EMPIRE', phone: 'group1', group: true, msgs: [
      ChatMsg(id: '4', text: 'Announcements: Welcome!', time: '2:28 PM', me: false),
    ]),
    ChatThread(name: 'RITIK', phone: '+91 99887 76655', msgs: [
      ChatMsg(id: '5', text: '???', time: '12:15 PM', me: true, seen: true),
    ]),
  ];

  Widget avatar(String? path, {double r = 24}) {
    if (path != null && path.isNotEmpty) {
      return CircleAvatar(radius: r, backgroundImage: FileImage(File(path)));
    }
    return CircleAvatar(radius: r, backgroundColor: Color(0xFF455A64), child: Icon(Icons.person, color: Color(0xFFCFD8DC), size: r * 1.25));
  }

  Future<void> pickStatusPhoto() async {
    final XFile? f = await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (f == null) return;
    final ctrl = TextEditingController();
    if (!mounted) return;
    Navigator.push(context, MaterialPageRoute(builder: (_) => Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(backgroundColor: Colors.black, title: Text('Status Preview')),
      body: Column(children: [
        Expanded(child: Center(child: Image.file(File(f.path), fit: BoxFit.contain))),
        Padding(padding: EdgeInsets.all(12), child: Row(children: [
          Expanded(child: TextField(controller: ctrl, decoration: InputDecoration(hintText: 'Add a caption...', filled: true, fillColor: Color(0xFF202C33), border: OutlineInputBorder(borderRadius: BorderRadius.circular(25), borderSide: BorderSide.none)))),
          SizedBox(width: 8),
          FloatingActionButton(mini: true, backgroundColor: Color(0xFF21C063), child: Icon(Icons.send, color: Colors.black), onPressed: () {
            setState(() => myStatuses.add(StatusItem(user: 'My status', time: 'Just now', text: ctrl.text, imgPath: f.path)));
            Navigator.pop(context);
          })
        ]))
      ]),
    )));
  }

  void openIncomingCall() {
    Navigator.push(context, MaterialPageRoute(builder: (_) => CallScreen(name: 'Biplob Bhai', incoming: true)));
  }

  @override
  Widget build(BuildContext context) {
    int totalUnread = chats.where((c) => c.unread > 0).length;
    List<ChatThread> filtered = chats.where((c) {
      if (filter == 'unread' && c.unread == 0) return false;
      if (filter == 'fav' && !c.fav) return false;
      if (filter == 'groups' && !c.group) return false;
      return c.name.toLowerCase().contains(query.toLowerCase());
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(['PulseChat', 'Updates', 'Communities', 'Calls'][tab], style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        actions: [
          IconButton(icon: Icon(Icons.camera_alt_outlined), onPressed: pickStatusPhoto),
          PopupMenuButton<String>(
            color: Color(0xFF233138),
            onSelected: (v) async {
              if (v == 'call') openIncomingCall();
              if (v == 'settings') {
                await Navigator.push(context, MaterialPageRoute(builder: (_) => SettingsScreen(
                  name: myName, phone: myPhone, mood: myMood, dpPath: myDpPath, pin: appPin,
                  readReceipts: readReceipts, showBanner: showPinBanner,
                  onUpdate: (n, m, dp, p, rr, sb) => setState(() { myName = n; myMood = m; myDpPath = dp; appPin = p; readReceipts = rr; showPinBanner = sb; }),
                )));
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: 'call', child: Text('Test Incoming Call')),
              PopupMenuItem(value: 'settings', child: Text('Settings')),
            ],
          ),
        ],
      ),
      body: [
        Column(children: [
          Padding(padding: EdgeInsets.fromLTRB(14, 4, 14, 10), child: TextField(
            onChanged: (v) => setState(() => query = v),
            decoration: InputDecoration(
              hintText: 'Search...', hintStyle: TextStyle(color: Color(0xFF8696A0)),
              prefixIcon: Icon(Icons.search, color: Color(0xFF8696A0)),
              filled: true, fillColor: Color(0xFF202C33), contentPadding: EdgeInsets.zero,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(28), borderSide: BorderSide.none),
            ),
          )),
          SingleChildScrollView(scrollDirection: Axis.horizontal, padding: EdgeInsets.symmetric(horizontal: 14), child: Row(children: [
            _chip('All', 'all'), SizedBox(width: 8),
            _chip(totalUnread > 0 ? 'Unread $totalUnread' : 'Unread', 'unread'), SizedBox(width: 8),
            _chip('Favorites', 'fav'), SizedBox(width: 8),
            _chip('Groups', 'groups'),
          ])),
          SizedBox(height: 6),
          Expanded(child: ListView.builder(itemCount: filtered.length, itemBuilder: (_, i) {
            final c = filtered[i];
            final last = c.msgs.isNotEmpty ? c.msgs.last : null;
            return ListTile(
              leading: avatar(null, r: 24),
              title: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text(c.name, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                Text(last?.time ?? '', style: TextStyle(fontSize: 12, color: c.unread > 0 ? Color(0xFF21C063) : Color(0xFF8696A0))),
              ]),
              subtitle: Row(children: [
                if (last != null && last.me) ...[Icon(Icons.done_all, size: 16, color: last.seen && readReceipts ? Color(0xFF53BDEB) : Color(0xFF8696A0)), SizedBox(width: 4)],
                Expanded(child: Text(last?.imgPath != null ? 'Photo' : (last?.text ?? ''), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: Color(0xFF8696A0)))),
                if (c.unread > 0) Container(padding: EdgeInsets.symmetric(horizontal: 7, vertical: 2), decoration: BoxDecoration(color: Color(0xFF21C063), borderRadius: BorderRadius.circular(12)), child: Text('${c.unread}', style: TextStyle(color: Colors.black, fontSize: 11, fontWeight: FontWeight.bold))),
              ]),
              onTap: () async {
                setState(() => c.unread = 0);
                await Navigator.push(context, MaterialPageRoute(builder: (_) => ChatScreen(thread: c, readReceipts: readReceipts, onChanged: () => setState(() {}))));
                setState(() {});
              },
            );
          })),
        ]),
        ListView(padding: EdgeInsets.all(14), children: [
          Text('Status', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ListTile(
            contentPadding: EdgeInsets.symmetric(vertical: 6),
            leading: Container(padding: EdgeInsets.all(2), decoration: BoxDecoration(shape: BoxShape.circle, border: myStatuses.isNotEmpty ? Border.all(color: Color(0xFF21C063), width: 2.5) : null), child: avatar(myDpPath, r: 24)),
            title: Text('My status', style: TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(myStatuses.isEmpty ? 'Tap to add status update' : '${myStatuses.length} update(s)', style: TextStyle(color: Color(0xFF8696A0))),
            onTap: () {
              if (myStatuses.isEmpty) pickStatusPhoto();
              else Navigator.push(context, MaterialPageRoute(builder: (_) => StatusViewer(item: myStatuses.last, canDelete: true, onDelete: () => setState(() => myStatuses.clear()))));
            },
          ),
          Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Text('Recent updates', style: TextStyle(color: Color(0xFF8696A0), fontWeight: FontWeight.w600))),
          ...friendStatuses.map((s) => ListTile(
            contentPadding: EdgeInsets.symmetric(vertical: 4),
            leading: Container(padding: EdgeInsets.all(2), decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Color(0xFF21C063), width: 2.5)), child: avatar(null, r: 23)),
            title: Text(s.user, style: TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(s.time, style: TextStyle(color: Color(0xFF8696A0))),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => StatusViewer(item: s))),
          ))
        ]),
        ListView(children: [
          ListTile(leading: CircleAvatar(radius: 24, backgroundColor: Color(0xFF2A3942), child: Icon(Icons.groups_outlined, color: Colors.white)), title: Text('New community', style: TextStyle(fontWeight: FontWeight.w600))),
          Divider(color: Color(0xFF1A252B), thickness: 6),
          ListTile(leading: CircleAvatar(radius: 24, backgroundColor: Color(0xFF103529), child: Icon(Icons.campaign_outlined, color: Color(0xFF21C063))), title: Text('ARYAN x EMPIRE', style: TextStyle(fontWeight: FontWeight.w600)), subtitle: Text('Announcements', style: TextStyle(color: Color(0xFF8696A0)))),
        ]),
        ListView(children: [
          ListTile(
            leading: CircleAvatar(radius: 24, backgroundColor: Color(0xFF103529), child: Icon(Icons.ring_volume, color: Color(0xFF21C063))),
            title: Text('Test Incoming Call Screen', style: TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF21C063))),
            subtitle: Text('Preview native incoming call animation', style: TextStyle(color: Color(0xFF8696A0))),
            onTap: openIncomingCall,
          ),
          ListTile(
            leading: avatar(null, r: 24),
            title: Text('Biplob Bhai', style: TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Row(children: [Icon(Icons.call_received, size: 15, color: Color(0xFF21C063)), SizedBox(width: 4), Text('Today, 4:10 PM', style: TextStyle(color: Color(0xFF8696A0)))]),
            trailing: Icon(Icons.videocam_outlined, color: Color(0xFF21C063)),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CallScreen(name: 'Biplob Bhai', incoming: false))),
          ),
        ]),
      ][tab],
      floatingActionButton: tab == 0
          ? FloatingActionButton(backgroundColor: Color(0xFF21C063), child: Icon(Icons.add_comment, color: Colors.black), onPressed: () {})
          : (tab == 1 ? FloatingActionButton(backgroundColor: Color(0xFF21C063), child: Icon(Icons.camera_alt, color: Colors.black), onPressed: pickStatusPhoto) : null),
      bottomNavigationBar: NavigationBar(
        backgroundColor: Color(0xFF0B141A),
        indicatorColor: Color(0xFF103529),
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: [
          NavigationDestination(icon: Badge(isLabelVisible: totalUnread > 0, label: Text('$totalUnread'), backgroundColor: Color(0xFF21C063), textColor: Colors.black, child: Icon(Icons.chat_outlined)), selectedIcon: Icon(Icons.chat, color: Color(0xFFD9FDD3)), label: 'Chats'),
          NavigationDestination(icon: Icon(Icons.donut_large), label: 'Updates'),
          NavigationDestination(icon: Icon(Icons.groups_outlined), label: 'Communities'),
          NavigationDestination(icon: Icon(Icons.call_outlined), label: 'Calls'),
        ],
      ),
    );
  }

  Widget _chip(String label, String key) {
    bool act = filter == key;
    return GestureDetector(
      onTap: () => setState(() => filter = key),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(color: act ? Color(0xFF103529) : Colors.transparent, borderRadius: BorderRadius.circular(20), border: Border.all(color: act ? Color(0xFF103529) : Color(0xFF233138))),
        child: Text(label, style: TextStyle(color: act ? Color(0xFF21C063) : Color(0xFF8696A0), fontWeight: act ? FontWeight.w600 : FontWeight.normal, fontSize: 13)),
      ),
    );
  }
}

class ChatScreen extends StatefulWidget {
  final ChatThread thread;
  final bool readReceipts;
  final VoidCallback onChanged;
  ChatScreen({required this.thread, required this.readReceipts, required this.onChanged});
  @override
  _ChatScreenState createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final ctrl = TextEditingController();
  final picker = ImagePicker();
  String? replyText;

  void send({String? img}) {
    if ((ctrl.text.trim().isEmpty && img == null) || widget.thread.blocked) return;
    final m = ChatMsg(id: '${DateTime.now().millisecondsSinceEpoch}', text: ctrl.text.trim(), time: 'Now', me: true, imgPath: img, quote: replyText);
    setState(() { widget.thread.msgs.add(m); ctrl.clear(); replyText = null; });
    widget.onChanged();
    Future.delayed(Duration(milliseconds: 900), () {
      if (!mounted) return;
      setState(() => m.seen = true);
      Future.delayed(Duration(seconds: 1), () {
        if (!mounted) return;
        setState(() => widget.thread.msgs.add(ChatMsg(id: '${DateTime.now().millisecondsSinceEpoch}', text: 'Native UI ekdum mast chal raha hai!', time: 'Now', me: false)));
        widget.onChanged();
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(children: [
          CircleAvatar(radius: 18, backgroundColor: Color(0xFF455A64), child: Icon(Icons.person, color: Color(0xFFCFD8DC), size: 22)),
          SizedBox(width: 10),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(widget.thread.name, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            Text(widget.thread.blocked ? 'blocked' : 'online', style: TextStyle(fontSize: 12, color: Color(0xFF21C063))),
          ]),
        ]),
        actions: [
          IconButton(icon: Icon(Icons.videocam_outlined), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CallScreen(name: widget.thread.name, incoming: false)))),
          IconButton(icon: Icon(Icons.call_outlined), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CallScreen(name: widget.thread.name, incoming: false)))),
        ],
      ),
      body: Column(children: [
        Expanded(child: ListView.builder(padding: EdgeInsets.all(12), itemCount: widget.thread.msgs.length, itemBuilder: (_, i) {
          final m = widget.thread.msgs[i];
          return Align(
            alignment: m.me ? Alignment.centerRight : Alignment.centerLeft,
            child: GestureDetector(
              onTap: () => showModalBottomSheet(context: context, backgroundColor: Color(0xFF182229), builder: (_) => Column(mainAxisSize: MainAxisSize.min, children: [
                ListTile(leading: Icon(Icons.reply), title: Text('Reply'), onTap: () { setState(() => replyText = m.text); Navigator.pop(context); }),
                ListTile(leading: Icon(Icons.copy), title: Text('Copy'), onTap: () { Clipboard.setData(ClipboardData(text: m.text)); Navigator.pop(context); }),
                ListTile(leading: Icon(Icons.delete_outline, color: Colors.redAccent), title: Text('Delete', style: TextStyle(color: Colors.redAccent)), onTap: () { setState(() => widget.thread.msgs.removeAt(i)); Navigator.pop(context); }),
              ])),
              child: Container(
                margin: EdgeInsets.only(bottom: 6), padding: EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
                decoration: BoxDecoration(color: m.me ? Color(0xFF005C4B) : Color(0xFF202C33), borderRadius: BorderRadius.circular(12)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  if (m.quote != null) Container(width: double.infinity, margin: EdgeInsets.only(bottom: 4), padding: EdgeInsets.all(6), decoration: BoxDecoration(color: Colors.black26, border: Border(left: BorderSide(color: Color(0xFF21C063), width: 3))), child: Text(m.quote!, style: TextStyle(fontSize: 12, color: Colors.white70))),
                  if (m.imgPath != null) Padding(padding: EdgeInsets.only(bottom: 4), child: ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.file(File(m.imgPath!), height: 180, fit: BoxFit.cover))),
                  if (m.text.isNotEmpty) Text(m.text, style: TextStyle(fontSize: 15)),
                  SizedBox(height: 2),
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    Text(m.time, style: TextStyle(fontSize: 10.5, color: Colors.white60)),
                    if (m.me) ...[SizedBox(width: 4), Icon(Icons.done_all, size: 15, color: m.seen && widget.readReceipts ? Color(0xFF53BDEB) : Colors.white60)],
                  ])
                ]),
              ),
            ),
          );
        })),
        if (replyText != null) Container(padding: EdgeInsets.symmetric(horizontal: 14, vertical: 8), color: Color(0xFF182229), child: Row(children: [Expanded(child: Text('Replying: $replyText', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: Color(0xFF21C063)))), GestureDetector(onTap: () => setState(() => replyText = null), child: Icon(Icons.close, size: 18))])),
        Padding(padding: EdgeInsets.all(8), child: Row(children: [
          Expanded(child: TextField(controller: ctrl, onChanged: (_) => setState(() {}), decoration: InputDecoration(
            hintText: 'Message', filled: true, fillColor: Color(0xFF202C33), contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            suffixIcon: IconButton(icon: Icon(Icons.camera_alt_outlined, color: Color(0xFF8696A0)), onPressed: () async { final f = await picker.pickImage(source: ImageSource.gallery, imageQuality: 80); if (f != null) send(img: f.path); }),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(25), borderSide: BorderSide.none),
          ))),
          SizedBox(width: 6),
          CircleAvatar(radius: 23, backgroundColor: Color(0xFF21C063), child: IconButton(icon: Icon(ctrl.text.trim().isEmpty ? Icons.mic : Icons.send, color: Colors.black), onPressed: () => send())),
        ]))
      ]),
    );
  }
}

class SettingsScreen extends StatefulWidget {
  final String name, phone, mood, dpPath, pin;
  final bool readReceipts, showBanner;
  final Function(String, String, String, String, bool, bool) onUpdate;
  SettingsScreen({required this.name, required this.phone, required this.mood, required this.dpPath, required this.pin, required this.readReceipts, required this.showBanner, required this.onUpdate});
  @override
  _SettingsScreenState createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late String name, mood, dpPath, pin;
  late bool rr, sb;
  final picker = ImagePicker();
  @override void initState() { super.initState(); name = widget.name; mood = widget.mood; dpPath = widget.dpPath; pin = widget.pin; rr = widget.readReceipts; sb = widget.showBanner; }
  void sync() => widget.onUpdate(name, mood, dpPath, pin, rr, sb);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Settings'), actions: [IconButton(icon: Icon(Icons.search), onPressed: () {})]),
      body: ListView(children: [
        Padding(padding: EdgeInsets.all(16), child: Row(children: [
          GestureDetector(
            onTap: () async { final f = await picker.pickImage(source: ImageSource.gallery, imageQuality: 75); if (f != null) { setState(() => dpPath = f.path); sync(); } },
            child: dpPath.isNotEmpty ? CircleAvatar(radius: 32, backgroundImage: FileImage(File(dpPath))) : CircleAvatar(radius: 32, backgroundColor: Color(0xFF455A64), child: Icon(Icons.person, color: Color(0xFFCFD8DC), size: 38)),
          ),
          SizedBox(width: 16),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name, style: TextStyle(fontSize: 19, fontWeight: FontWeight.w600)),
            Text(widget.phone, style: TextStyle(color: Color(0xFF8696A0))),
            SizedBox(height: 6),
            Container(padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(border: Border.all(color: Color(0xFF233138)), borderRadius: BorderRadius.circular(16)), child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.sentiment_satisfied_alt, size: 15, color: Color(0xFF21C063)), SizedBox(width: 6), Text(mood, style: TextStyle(color: Color(0xFF21C063), fontSize: 12.5))]))
          ])),
          IconButton(icon: Icon(Icons.qr_code, color: Color(0xFF21C063)), onPressed: () {}),
        ])),
        if (sb) Container(margin: EdgeInsets.symmetric(horizontal: 16, vertical: 6), padding: EdgeInsets.all(14), decoration: BoxDecoration(color: Color(0xFF0D2B22), borderRadius: BorderRadius.circular(14)), child: Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Finish security setup', style: TextStyle(fontWeight: FontWeight.bold)), SizedBox(height: 4), Text('Protect your account with a 4-digit PIN', style: TextStyle(fontSize: 13, color: Colors.white70))])),
          IconButton(icon: Icon(Icons.close, size: 18), onPressed: () { setState(() => sb = false); sync(); })
        ])),
        _tile(Icons.currency_rupee, 'Payments', null),
        _tile(Icons.devices, 'Linked devices', 'Use on other devices'),
        _tile(Icons.key_outlined, 'Account', 'Security PIN lock, change number'),
        SwitchListTile(secondary: Icon(Icons.lock_outline, color: Color(0xFF8696A0)), title: Text('Privacy (Blue Ticks)'), subtitle: Text('Show read receipts', style: TextStyle(color: Color(0xFF8696A0))), value: rr, activeColor: Color(0xFF21C063), onChanged: (v) { setState(() => rr = v); sync(); }),
        _tile(Icons.chat_outlined, 'Chats', 'Theme, wallpapers, chat history'),
        _tile(Icons.notifications_none, 'Notifications', 'Message, group & call tones'),
        _tile(Icons.language, 'App language', "English (device's language)"),
        _tile(Icons.help_outline, 'Help and feedback', 'Help Center, privacy policy'),
        _tile(Icons.person_add_outlined, 'Invite a friend', null),
      ]),
    );
  }

  Widget _tile(IconData ico, String title, String? sub) => ListTile(
    leading: Icon(ico, color: Color(0xFF8696A0)),
    title: Text(title),
    subtitle: sub != null ? Text(sub, style: TextStyle(color: Color(0xFF8696A0), fontSize: 13)) : null,
    onTap: () {},
  );
}

class StatusViewer extends StatelessWidget {
  final StatusItem item;
  final bool canDelete;
  final VoidCallback? onDelete;
  StatusViewer({required this.item, this.canDelete = false, this.onDelete});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: item.imgPath != null ? Colors.black : item.bg,
      body: SafeArea(child: GestureDetector(
        onTap: () => Navigator.pop(context),
        child: Column(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Padding(padding: EdgeInsets.all(14), child: Column(children: [
            LinearProgressIndicator(value: 1, color: Colors.white, backgroundColor: Colors.white24),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text(item.user, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              if (canDelete) IconButton(icon: Icon(Icons.delete_outline), onPressed: () { onDelete?.call(); Navigator.pop(context); })
            ])
          ])),
          if (item.imgPath != null) Expanded(child: Image.file(File(item.imgPath!), fit: BoxFit.contain))
          else Center(child: Padding(padding: EdgeInsets.all(24), child: Text(item.text, textAlign: TextAlign.center, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)))),
          Padding(padding: EdgeInsets.all(16), child: Text(item.imgPath != null ? item.text : 'Tap to close', style: TextStyle(color: Colors.white70)))
        ]),
      )),
    );
  }
}

class CallScreen extends StatefulWidget {
  final String name;
  final bool incoming;
  CallScreen({required this.name, required this.incoming});
  @override
  _CallScreenState createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen> with SingleTickerProviderStateMixin {
  late AnimationController _anim;
  late bool isIncoming;
  int sec = 0;
  Timer? t;
  @override
  void initState() {
    super.initState();
    isIncoming = widget.incoming;
    _anim = AnimationController(vsync: this, duration: Duration(milliseconds: 900))..repeat(reverse: true);
    if (!isIncoming) startTimer();
  }
  void startTimer() { t = Timer.periodic(Duration(seconds: 1), (_) => setState(() => sec++)); }
  @override void dispose() { _anim.dispose(); t?.cancel(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    String tm = '${(sec ~/ 60).toString().padLeft(2, '0')}:${(sec % 60).toString().padLeft(2, '0')}';
    return Scaffold(
      backgroundColor: Color(0xFF0B141A),
      body: SafeArea(child: Column(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Padding(padding: EdgeInsets.only(top: 30), child: Column(children: [
          Text('End-to-end encrypted', style: TextStyle(color: Color(0xFF8696A0), fontSize: 12)),
          SizedBox(height: 18),
          Text(widget.name, style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
          SizedBox(height: 6),
          Text(isIncoming ? 'Incoming PulseChat call' : (sec == 0 ? 'Ringing...' : tm), style: TextStyle(color: Color(0xFF21C063), fontSize: 15)),
        ])),
        ScaleTransition(scale: Tween(begin: 1.0, end: 1.15).animate(_anim), child: CircleAvatar(radius: 64, backgroundColor: Color(0xFF103529), child: Icon(Icons.person, size: 70, color: Color(0xFF21C063)))),
        Padding(padding: EdgeInsets.only(bottom: 36), child: isIncoming
          ? Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
              FloatingActionButton.large(heroTag: 'd', backgroundColor: Color(0xFFEA0038), child: Icon(Icons.call_end, color: Colors.white), onPressed: () => Navigator.pop(context)),
              FloatingActionButton.large(heroTag: 'a', backgroundColor: Color(0xFF21C063), child: Icon(Icons.call, color: Colors.black), onPressed: () { setState(() => isIncoming = false); startTimer(); }),
            ])
          : Container(padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12), decoration: BoxDecoration(color: Color(0xFF202C33), borderRadius: BorderRadius.circular(30)), child: Row(mainAxisSize: MainAxisSize.min, children: [
              IconButton(icon: Icon(Icons.volume_up), onPressed: () {}), SizedBox(width: 20),
              IconButton(icon: Icon(Icons.mic_off), onPressed: () {}), SizedBox(width: 20),
              CircleAvatar(backgroundColor: Color(0xFFEA0038), child: IconButton(icon: Icon(Icons.call_end, color: Colors.white), onPressed: () => Navigator.pop(context))),
            ])),
        )
      ])),
    );
  }
}
