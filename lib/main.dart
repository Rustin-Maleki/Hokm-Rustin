import 'package:flutter/material.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;

const SERVER_URL = String.fromEnvironment('SERVER_URL', defaultValue: 'http://10.0.2.2:4000');

void main() {
  runApp(const HokmRastinApp());
}

class HokmRastinApp extends StatelessWidget {
  const HokmRastinApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'حکم راستین',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF7C91FF), brightness: Brightness.dark),
        useMaterial3: true,
        fontFamily: 'Roboto',
      ),
      home: const LobbyPage(),
    );
  }
}

class LobbyPage extends StatefulWidget {
  const LobbyPage({super.key});

  @override
  State<LobbyPage> createState() => _LobbyPageState();
}

class _LobbyPageState extends State<LobbyPage> {
  final nameCtrl = TextEditingController();
  final roomCtrl = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0b1220),
      body: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 420),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF10182a),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFF24324f)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('حکم راستین', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900)),
              const SizedBox(height: 12),
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'نام شما',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              FilledButton(
                onPressed: () {
                  Navigator.push(context, MaterialPageRoute(
                    builder: (_) => TablePage(createRoomName: nameCtrl.text.isEmpty ? 'میزبان' : nameCtrl.text),
                  ));
                },
                child: const Text('ساختن اتاق جدید'),
              ),
              const Divider(height: 24),
              TextField(
                controller: roomCtrl,
                decoration: const InputDecoration(
                  labelText: 'کد اتاق',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: () {
                  Navigator.push(context, MaterialPageRoute(
                    builder: (_) => TablePage(joinRoomId: roomCtrl.text.trim(), joinName: nameCtrl.text.isEmpty ? 'مهمان' : nameCtrl.text),
                  ));
                },
                child: const Text('ورود به اتاق'),
              ),
              const SizedBox(height: 8),
              const Text('سرور باید روی پورت 4000 در دسترس باشد.\nروی شبیه‌ساز اندروید: 10.0.2.2:4000', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFF8aa0cf), fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }
}

class TablePage extends StatefulWidget {
  final String? createRoomName;
  final String? joinRoomId;
  final String? joinName;
  const TablePage({super.key, this.createRoomName, this.joinRoomId, this.joinName});

  @override
  State<TablePage> createState() => _TablePageState();
}

class _TablePageState extends State<TablePage> {
  late IO.Socket socket;
  Map<String, dynamic>? state;

  @override
  void initState() {
    super.initState();
    socket = IO.io(SERVER_URL, IO.OptionBuilder().setTransports(['websocket']).build());
    socket.on('connect', (_) {
      if (widget.createRoomName != null) {
        socket.emit('createRoom', {'name': widget.createRoomName});
        socket.once('roomCreated', (data) {
          // no-op; server will push state
        });
      } else if (widget.joinRoomId != null) {
        socket.emit('joinRoom', {'roomId': widget.joinRoomId, 'name': widget.joinName});
      }
    });
    socket.on('state', (data) {
      setState(() {
        state = Map<String, dynamic>.from(data);
      });
    });
    socket.on('errorMessage', (msg) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg.toString())));
    });
  }

  @override
  void dispose() {
    socket.dispose();
    super.dispose();
  }

  void playCard(Map card) {
    socket.emit('playCard', card);
  }
  void setTrump(String s) {
    socket.emit('setTrump', s);
  }

  @override
  Widget build(BuildContext context) {
    if (state == null) {
      return const Scaffold(
        backgroundColor: Color(0xFF0b1220),
        body: Center(child: Text('در حال اتصال...')),
      );
    }
    final trick = state!['trick'] ?? {'plays': []};
    final you = state!['you'];
    final isHakem = you != null && state!['hakemSeat'] == you['seat'];
    final currentTurn = state!['currentTurnSeat'];

    return Scaffold(
      backgroundColor: const Color(0xFF0b1220),
      appBar: AppBar(
        title: const Text('حکم راستین'),
        backgroundColor: const Color(0xFF10182a),
      ),
      body: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          children: [
            _Scoreboard(points: state!['points'] ?? [0,0], tricks: state!['tricksWon'] ?? [0,0]),
            const SizedBox(height: 8),
            if (state!['status'] == 'choosing_trump' && isHakem)
              _TrumpPicker(onPick: setTrump),
            const SizedBox(height: 8),
            Expanded(
              child: _TableArea(
                state: state!,
                trick: trick,
              ),
            ),
            const SizedBox(height: 8),
            _HandBar(
              cards: List<Map>.from(state!['yourHand'] ?? []),
              yourTurn: currentTurn == (you?['seat']),
              leadSuit: trick['leadSuit'],
              onPlay: playCard,
            ),
          ],
        ),
      ),
    );
  }
}

class _Scoreboard extends StatelessWidget {
  final List points;
  final List tricks;
  const _Scoreboard({required this.points, required this.tricks});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: _box('امتیاز بازی', '${points[0]} - ${points[1]}')),
        const SizedBox(width: 8),
        Expanded(child: _box('برهای این دست', '${tricks[0]} - ${tricks[1]}')),
      ],
    );
  }

  Widget _box(String title, String value) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: const Color(0xFF10182a), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFF24324f))),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(color: Color(0xFFa4b4d6), fontSize: 12)),
      const SizedBox(height: 4),
      Text(value, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800)),
    ]),
  );
}

class _TrumpPicker extends StatelessWidget {
  final void Function(String) onPick;
  const _TrumpPicker({required this.onPick});

  @override
  Widget build(BuildContext context) {
    final suits = const [
      ['S','♠ پیک'],
      ['H','♥ دل'],
      ['D','♦ خشت'],
      ['C','♣ گشنیز'],
    ];
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: const Color(0xFF10182a), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFF24324f))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('حَکم را انتخاب کن', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final s in suits)
            OutlinedButton(onPressed: ()=>onPick(s[0] as String), child: Text(s[1] as String)),
        ]),
      ]),
    );
  }
}

class _TableArea extends StatelessWidget {
  final Map state;
  final Map trick;
  const _TableArea({required this.state, required this.trick});

  String glyph(String s) => {'S':'♠','H':'♥','D':'♦','C':'♣'}[s] ?? s;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF0f172a),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFF24324f)),
      ),
      child: Stack(
        children: [
          Positioned(left: 10, top: 8, child: Text(state['trump'] != null ? 'حَکم: ${glyph(state['trump'])}' : '...')),
          Positioned(right: 10, top: 8, child: Text(state['message'] ?? '')),
          for (final p in List<Map>.from(state['players'] ?? []))
            Positioned(
              left: p['seat']==0 ? MediaQuery.of(context).size.width/2 - 60 : (p['seat']==1 ? null : 8),
              right: p['seat']==1 ? 8 : null,
              top: p['seat']==0 ? 8 : (p['seat']==1 || p['seat']==3 ? MediaQuery.of(context).size.height*0.15 : null),
              bottom: p['seat']==2 ? 8 : null,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(color: const Color(0xFF0e1628), borderRadius: BorderRadius.circular(999), border: Border.all(color: const Color(0xFF22304d))),
                child: Text(
                  '${p['name']}${p['seat']==state['hakemSeat'] ? ' 👑' : ''}',
                  style: TextStyle(color: (state['currentTurnSeat']==p['seat']) ? Colors.black : const Color(0xFFcfe1ff), backgroundColor: (state['currentTurnSeat']==p['seat']) ? const Color(0xFFfbbf24) : Colors.transparent),
                ),
              ),
            ),
          Positioned(
            left: MediaQuery.of(context).size.width/2 - 80,
            top: MediaQuery.of(context).size.height*0.12,
            child: Row(
              children: [
                for (final pl in List<Map>.from(trick['plays'] ?? []))
                  Container(
                    width: 60, height: 84, margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                    child: Center(child: Text('${pl['card']['rank']}${glyph(pl['card']['suit'])}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18))),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HandBar extends StatelessWidget {
  final List<Map> cards;
  final bool yourTurn;
  final String? leadSuit;
  final void Function(Map) onPlay;
  const _HandBar({required this.cards, required this.yourTurn, required this.leadSuit, required this.onPlay});

  bool _mustFollow(Map c) {
    if (!yourTurn) return true;
    if (leadSuit == null) return false;
    if (c['suit'] == leadSuit) return false;
    final hasLead = cards.any((x)=> x['suit'] == leadSuit);
    return hasLead;
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final c in [...cards]..sort((a,b){
            const oS = {'S':0,'H':1,'D':2,'C':3};
            const oR = {'A':12,'K':11,'Q':10,'J':9,'10':8,'9':7,'8':6,'7':5,'6':4,'5':3,'4':2,'3':1,'2':0};
            final s = (oS[a['suit']] ?? 0) - (oS[b['suit']] ?? 0);
            if (s != 0) return s;
            return (oR[a['rank']] ?? 0) - (oR[b['rank']] ?? 0);
          }) )
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Opacity(
                opacity: (_mustFollow(c) || !yourTurn) ? 0.4 : 1.0,
                child: ElevatedButton(
                  onPressed: (_mustFollow(c) || !yourTurn) ? null : () => onPlay(c),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Colors.black, padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12)),
                  child: Text('${c['rank']}${{'S':'♠','H':'♥','D':'♦','C':'♣'}[c['suit']]}', style: const TextStyle(fontWeight: FontWeight.w800)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
