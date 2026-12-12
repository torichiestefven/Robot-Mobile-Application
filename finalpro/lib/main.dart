import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:audioplayers/audioplayers.dart';
import 'dart:async';

const rosUrl = 'ws://172.20.10.5:9090';
//const rosUrl = 'ws://localhost/:9090';

const cP1 = Color(0xFFD32F2F); // pallet 1
const cP2 = Color(0xFF2E7D32); // pallet 2
const cBg = Color(0xFFEEF2F4);
const cBelt = Color(0xFF2B3640);
const waktuPindah = Duration(seconds: 3); //dummy waktu robot pindahin barrel

enum Conveyor { kosong, pallet1, pallet2 }

class LogEntry {
  final DateTime waktu;
  final String pallet; 
  final String pesan;
  LogEntry(this.waktu, this.pallet, this.pesan);
}

String dua(int n) => n.toString().padLeft(2, '0');
String jam(DateTime t) => '${dua(t.hour)}:${dua(t.minute)}:${dua(t.second)}';
String tgl(DateTime t) => '${dua(t.day)}/${dua(t.month)}/${t.year}';

Color warnaPallet(String nama) {
  if (nama == 'Pallet 1') return cP1;
  if (nama == 'Pallet 2') return cP2;
  return Colors.blueGrey;
}

void main() => runApp(const RobotApp());

class RobotApp extends StatelessWidget {
  const RobotApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Panel Robot Palet',
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: cP1,
        scaffoldBackgroundColor: cBg,
        appBarTheme: const AppBarTheme(
          backgroundColor: cBg,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: false,
          titleTextStyle: TextStyle(
              color: Color(0xFF17202A),
              fontSize: 20,
              fontWeight: FontWeight.w700),
        ),
      ),
      home: const PanelPage(),
    );
  }
}

class Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  const Panel(
      {super.key, required this.child, this.padding = const EdgeInsets.all(16)});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: Color(0xFFDDE3E8)),
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

// main page
class PanelPage extends StatefulWidget {
  const PanelPage({super.key});

  @override
  State<PanelPage> createState() => _PanelPageState();
}
//arlet
class AlertPanel extends StatefulWidget {
  final bool aktif; // ada pallet penuh
  final bool bisu; // buzzer dibisukan
  final VoidCallback onTapBuzzer;

  const AlertPanel({
    super.key,
    required this.aktif,
    required this.bisu,
    required this.onTapBuzzer,
  });

  @override
  State<AlertPanel> createState() => _AlertPanelState();
}

class _AlertPanelState extends State<AlertPanel>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 600));

  @override
  void initState() {
    super.initState();
    if (widget.aktif) _c.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(AlertPanel old) {
    super.didUpdateWidget(old);
    if (widget.aktif != old.aktif) {
      if (widget.aktif) {
        _c.repeat(reverse: true);
      } else {
        _c.stop();
        _c.value = 0;
      }
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final aktif = widget.aktif;
    final bunyi = aktif && !widget.bisu;

    final String hint;
    if (!aktif) {
      hint = 'Normal';
    } else if (widget.bisu) {
      hint = 'Buzzer dibisukan';
    } else {
      hint = 'Ketuk buzzer untuk bisukan';
    }

    return Panel(
      padding: const EdgeInsets.all(14),
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = _c.value;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('ALERT',
                  style: TextStyle(
                      fontSize: 11, letterSpacing: 1, color: Colors.black54)),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // LED
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: aktif
                            ? Color.lerp(
                                Colors.red.shade600, Colors.red.shade300, t)
                            : Colors.red.shade100,
                        border: Border.all(
                            color: aktif
                                ? Colors.red.shade900
                                : Colors.red.shade200,
                            width: 2),
                        boxShadow: aktif
                            ? [
                                BoxShadow(
                                  color: Colors.red.withOpacity(0.35 + 0.4 * t),
                                  blurRadius: 12 + 10 * t,
                                  spreadRadius: 2,
                                )
                              ]
                            : null,
                      ),
                    ),
                    const SizedBox(width: 18),
                    // Buzzer (ketuk untuk bisukan)
                    GestureDetector(
                      onTap: aktif ? widget.onTapBuzzer : null,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Transform.translate(
                            offset: Offset(bunyi ? (t - 0.5) * 4 : 0, 0),
                            child: Container(
                              width: 36,
                              height: 36,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: cBelt,
                                border: Border.all(
                                    color: Colors.black87, width: 2),
                              ),
                              child: Container(
                                width: 10,
                                height: 10,
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Color(0xFF55626E),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 2),
                          Icon(
                            aktif && widget.bisu
                                ? Icons.volume_off
                                : Icons.volume_up,
                            size: 20,
                            color: bunyi
                                ? Colors.deepOrange
                                    .withOpacity(0.5 + 0.5 * t)
                                : Colors.black26,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Text(hint,
                  style: TextStyle(
                      fontSize: 11,
                      color: aktif ? Colors.red.shade700 : Colors.black45,
                      fontWeight: aktif ? FontWeight.w600 : FontWeight.w400)),
            ],
          );
        },
      ),
    );
  }
}
class _PanelPageState extends State<PanelPage> {
  bool robotOn = false;
  bool restarting = false;
  bool bisu = false;
  Conveyor conveyor = Conveyor.kosong;
  int pallet1 = 0; // jumlah terisi
  int pallet2 = 0;
  final List<LogEntry> logs = []; 
  Timer? _timerPindah;
  final AudioPlayer _player = AudioPlayer();
  WebSocketChannel? channel;
  String warnaTerakhir = 'none';

  @override
  void initState() {
    super.initState();
    sambungRos();
  }

  Future<void> sambungRos() async {
    try {
      final ch = WebSocketChannel.connect(Uri.parse(rosUrl));
      channel = ch;
      await ch.ready;
      ch.sink.add(jsonEncode({
        'op': 'subscribe',
        'topic': '/detected_color',
        'type': 'std_msgs/msg/String',
      }));
      await for (final raw in ch.stream) {
        final data = jsonDecode(raw as String);
        if (data['op'] == 'publish') terimaWarna(data['msg']['data']);
      }
    } catch (e) {
      debugPrint('Koneksi ROS gagal: $e');
    }
    //retry
    await Future.delayed(const Duration(seconds: 2));
    if (mounted) sambungRos();
  }

  void terimaWarna(String warna) {
    if (!mounted || !robotOn || restarting) return;
    if (warna == warnaTerakhir) return; // hanya saat warna berubah
    warnaTerakhir = warna;
    if (warna == 'red') {
      deteksiBarrel(Conveyor.pallet1);
    } else if (warna == 'green') {
      deteksiBarrel(Conveyor.pallet2);
    }
  }
  // Ada pallet yang penuh
  bool get palletFull => pallet1 >= 9 || pallet2 >= 9;
  bool get alarmBunyi => palletFull && !bisu;
  //nunggu restart
  bool get terblokir {
    if (pallet1 >= 9 && pallet2 >= 9) return true;
    if (conveyor == Conveyor.pallet1 && pallet1 >= 9) return true;
    if (conveyor == Conveyor.pallet2 && pallet2 >= 9) return true;
    return false;
  }

  //udh restart
  bool get bisaTambah =>
      robotOn && !restarting && conveyor != Conveyor.kosong && !terblokir;

  String get statusTeks {
    if (restarting) return 'Restarting...';
    if (!robotOn) return 'Offline';
    if (terblokir) return 'Wait to replace palet';
    return 'Ready';
  }

  Color get statusWarna {
    if (restarting) return Colors.indigo;
    if (!robotOn) return Colors.blueGrey.shade600;
    if (terblokir) return Colors.deepOrange.shade600;
    return const Color(0xFF1F9D55);
  }

  IconData get statusIkon {
    if (restarting) return Icons.sync;
    if (!robotOn) return Icons.power_settings_new;
    if (terblokir) return Icons.pause_circle;
    return Icons.check_circle;
  }

  Future<void> sinkronSuara() async {
    if (alarmBunyi) {
      await _player.setReleaseMode(ReleaseMode.loop);
      await _player.play(AssetSource('beep.mp3'));
    } else {
      await _player.stop();
    }
  }
  
  @override
  void dispose() {
    _player.dispose();
    channel?.sink.close();
    _timerPindah?.cancel();
    super.dispose();
  }
  void tambahLog(String pallet, String pesan) {
    logs.insert(0, LogEntry(DateTime.now(), pallet, pesan));
  }

  void toggleRobot(bool nilai) {
    warnaTerakhir = 'none';
    setState(() {
      robotOn = nilai;
      if (!nilai) {
      conveyor = Conveyor.kosong;
      _timerPindah?.cancel();
    }
      tambahLog('Sistem', nilai ? 'Robot dinyalakan' : 'Robot dimatikan');
    });
  }
    void toggleBisu() {
    setState(() => bisu = !bisu);
    sinkronSuara();
  }
  //
  void deteksiBarrel(Conveyor c) {
    if (!robotOn || restarting) return;
    if (conveyor != Conveyor.kosong) return;
    setState(() => conveyor = c);
    mulaiPemindahan();
  }

  void mulaiPemindahan() {
    _timerPindah?.cancel(); 
    if (!bisaTambah) return; 
    _timerPindah = Timer(waktuPindah, () {
      if (!mounted) return;
      if (bisaTambah) tambahKePallet(); 
    });
  }
  void tambahKePallet() {
    final n = conveyor == Conveyor.pallet1 ? 1 : 2;
    setState(() {
      final int k;
      if (n == 1) {
        pallet1++;
        k = pallet1;
      } else {
        pallet2++;
        k = pallet2;
      }
      conveyor = Conveyor.kosong; 
      if (k == 9) bisu = false;  
      tambahLog('Pallet $n',
          k == 9 ? 'Slot 9 terisi, pallet penuh' : 'Slot $k terisi');
    });
    sinkronSuara();
  }

  void replacePalet() {
    setState(() {
      if (pallet1 >= 9) {
        pallet1 = 0;
        tambahLog('Pallet 1', 'Pallet diganti, kembali kosong');
      }
      if (pallet2 >= 9) {
        pallet2 = 0;
        tambahLog('Pallet 2', 'Pallet diganti, kembali kosong');
      }
      bisu = false; 
    });
    sinkronSuara();
    mulaiPemindahan();
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('Pallet diganti. Robot melanjutkan pekerjaan.'),
      behavior: SnackBarBehavior.floating,
    ));
  }

  Future<void> restart() async {
    warnaTerakhir = 'none';
    final ya = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Restart sistem?'),
        content:
            const Text('Robot dimulai ulang dan kedua pallet dikosongkan.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Batal')),
          FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Restart')),
        ],
      ),
    );
    if (ya != true) return;

    setState(() {
      restarting = true;
      conveyor = Conveyor.kosong;
      _timerPindah?.cancel(); 
    });
    if (!mounted) return;
    setState(() {
      conveyor = Conveyor.kosong;
      warnaTerakhir = 'none';
    });
    await Future<void>.delayed(const Duration(seconds: 2));
    if (!mounted) return;
    setState(() {
      pallet1 = 0;
      pallet2 = 0;
      bisu = false;
      restarting = false;
      tambahLog('Sistem', 'Sistem di-restart, semua pallet kosong');
    });
    sinkronSuara();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Panel Robot Palet'),
        actions: [
          TextButton.icon(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => AdminPage(logs: logs)),
            ),
            icon: const Icon(Icons.admin_panel_settings),
            label: const Text('Panel Admin'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(flex: 3, child: statusPanel()),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: AlertPanel(
                            aktif: palletFull,
                            bisu: bisu,
                            onTapBuzzer: toggleBisu,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  conveyorPanel(),
                  const SizedBox(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                          child: PalletCard(
                              nama: 'Pallet 1', warna: cP1, terisi: pallet1)),
                      const SizedBox(width: 12),
                      Expanded(
                          child: PalletCard(
                              nama: 'Pallet 2', warna: cP2, terisi: pallet2)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: palletFull && !restarting ? replacePalet : null,
                    icon: const Icon(Icons.swap_horiz),
                    label: const Text('Replace palet'),
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.deepOrange.shade600,
                      minimumSize: const Size.fromHeight(54),
                      textStyle: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: restarting ? null : restart,
                    icon: const Icon(Icons.restart_alt),
                    label: const Text('Restart'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(54),
                      textStyle: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  //on off
  Widget statusPanel() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: statusWarna,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Switch(
                value: robotOn,
                onChanged: restarting ? null : toggleRobot,
                activeColor: Colors.white,
                activeTrackColor: Colors.white38,
                inactiveThumbColor: Colors.white,
                inactiveTrackColor: Colors.black26,
              ),
              const SizedBox(width: 6),
              Text(robotOn ? 'ON' : 'OFF',
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 16)),
            ],
          ),
          const SizedBox(height: 8),
          const Text('STATUS ROBOT :',
              style: TextStyle(
                  color: Colors.white70, fontSize: 11, letterSpacing: 1)),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(statusIkon, color: Colors.white, size: 18),
              const SizedBox(width: 6),
              Expanded(
                child: Text(statusTeks,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w800)),
              ),
            ],
          ),
        ],
      ),
    );
}

  //conveyor
  Widget conveyorPanel() {
    final String teks;
    final Color? warna;
    switch (conveyor) {
      case Conveyor.kosong:
        teks = 'Kosong';
        warna = null;
        break;
      case Conveyor.pallet1:
        teks = 'Barrel P1';
        warna = cP1;
        break;
      case Conveyor.pallet2:
        teks = 'Barrel P2';
        warna = cP2;
        break;
    }

    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Barang di conveyor',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Container(
              height: 120,
              color: cBelt,
              child: Stack(
                children: [
                  // garis-garis belt
                  Positioned.fill(
                    child: Row(
                      children: List.generate(
                        28,
                        (i) => Expanded(
                          child: Container(
                              color: i.isEven
                                  ? const Color(0x14FFFFFF)
                                  : Colors.transparent),
                        ),
                      ),
                    ),
                  ),
                  // rel atas dan bawah
                  Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: Container(height: 8, color: Colors.black38)),
                  Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      child: Container(height: 8, color: Colors.black38)),
                  // barang
                  Center(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      transitionBuilder: (c, a) => ScaleTransition(
                          scale: a,
                          child: FadeTransition(opacity: a, child: c)),
                      child: Container(
                        key: ValueKey(conveyor),
                        width: 150,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        decoration: BoxDecoration(
                          color: warna ?? Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                          border: warna == null
                              ? Border.all(color: Colors.white38, width: 2)
                              : null,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                                warna == null
                                    ? Icons.check_box_outline_blank
                                    : Icons.inventory_2,
                                color: warna == null
                                    ? Colors.white54
                                    : Colors.white,
                                size: 28),
                            const SizedBox(height: 4),
                            Text(teks,
                                style: TextStyle(
                                    color: warna == null
                                        ? Colors.white54
                                        : Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

//pallet card
class PalletCard extends StatelessWidget {
  final String nama;
  final Color warna;
  final int terisi;

  const PalletCard({
    super.key,
    required this.nama,
    required this.warna,
    required this.terisi,
  });

  @override
  Widget build(BuildContext context) {
    final penuh = terisi >= 9;
    return Panel(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(nama,
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w800)),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: penuh ? Colors.deepOrange.shade600 : cBg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(penuh ? 'PENUH' : '$terisi/9',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: penuh ? Colors.white : Colors.black54)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 6,
            crossAxisSpacing: 6,
            children: List.generate(9, (i) {
              final isi = i < terisi;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOut,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isi ? warna : const Color(0xFFE6EBEE),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text('${i + 1}',
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: isi ? Colors.white : Colors.black26)),
              );
            }),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: terisi / 9,
              minHeight: 6,
              color: warna,
              backgroundColor: const Color(0xFFE6EBEE),
            ),
          ),
        ],
      ),
    );
  }
}

//admin page
class AdminPage extends StatefulWidget {
  final List<LogEntry> logs; // nanti: ganti dengan data dari Firebase
  const AdminPage({super.key, required this.logs});

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  String filter = 'Semua';

  // Log terbaru milik satu pallet (log terbaru ada di indeks 0)
  LogEntry? terbaru(String nama) {
    for (final e in widget.logs) {
      if (e.pallet == nama) return e;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final tampil = filter == 'Semua'
        ? widget.logs
        : widget.logs.where((e) => e.pallet == filter).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Panel Admin')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text('Riwayat data',
                            style: TextStyle(
                                fontSize: 18, fontWeight: FontWeight.w800)),
                      ),
                      const Chip(
                        avatar: Icon(Icons.cloud_off, size: 18),
                        label: Text('Firebase belum terhubung'),
                      ),
                    ],
                  ),
                ),
                // Update terbaru Pallet 1 dan Pallet 2
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                          child: UpdateTerbaru(
                              nama: 'Pallet 1', entry: terbaru('Pallet 1'))),
                      const SizedBox(width: 12),
                      Expanded(
                          child: UpdateTerbaru(
                              nama: 'Pallet 2', entry: terbaru('Pallet 2'))),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Wrap(
                      spacing: 8,
                      children: ['Semua', 'Pallet 1', 'Pallet 2', 'Sistem']
                          .map((nama) => ChoiceChip(
                                label: Text(nama),
                                selected: filter == nama,
                                onSelected: (_) =>
                                    setState(() => filter = nama),
                              ))
                          .toList(),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: tampil.isEmpty
                      ? const Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.history,
                                  size: 48, color: Colors.black26),
                              SizedBox(height: 8),
                              Text('Belum ada log',
                                  style: TextStyle(color: Colors.black45)),
                            ],
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                          itemCount: tampil.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 8),
                          itemBuilder: (context, i) =>
                              LogCell(entry: tampil[i]),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

//summary di admin
class UpdateTerbaru extends StatelessWidget {
  final String nama;
  final LogEntry? entry;
  const UpdateTerbaru({super.key, required this.nama, required this.entry});

  @override
  Widget build(BuildContext context) {
    final e = entry;
    final warna = warnaPallet(nama);
    return Panel(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration:
                    BoxDecoration(color: warna, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Text(nama,
                  style:
                      TextStyle(color: warna, fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 6),
          const Text('Update terbaru',
              style: TextStyle(fontSize: 12, color: Colors.black54)),
          const SizedBox(height: 2),
          Text(e == null ? 'Belum ada update' : e.pesan,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: e == null ? Colors.black38 : null)),
          if (e != null)
            Text(jam(e.waktu),
                style: const TextStyle(fontSize: 12, color: Colors.black54)),
        ],
      ),
    );
  }
}

class LogCell extends StatelessWidget {
  final LogEntry entry;
  const LogCell({super.key, required this.entry});

  @override
  Widget build(BuildContext context) {
    final warna = warnaPallet(entry.pallet);
    return Panel(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: warna,
            child: Icon(
                entry.pallet == 'Sistem' ? Icons.settings : Icons.inventory_2,
                color: Colors.white,
                size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(entry.pesan,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text('${tgl(entry.waktu)}  ${jam(entry.waktu)}',
                    style:
                        const TextStyle(fontSize: 12, color: Colors.black54)),
              ],
            ),
          ),
          Text(entry.pallet,
              style: TextStyle(color: warna, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}