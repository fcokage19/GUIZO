import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dailychallenge.dart';
import 'logic.dart';
import 'modes.dart';
import 'theme.dart';
import 'widgets.dart';

const subs = [
  'Guess the 5-letter word',
  'Crack the color code',
  'Crack the digit code'
];

class homescreen extends StatefulWidget {
  const homescreen({super.key});
  @override
  State<homescreen> createState() => homescreenstate();
}

class homescreenstate extends State<homescreen> {
  final endless = [0, 0, 0], dly = [0, 0, 0];

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    for (var m = 0; m < 3; m++) {
      endless[m] = await endlessstreak(m);
      dly[m] = await dailystreak(m);
    }
    if (mounted) setState(() {});
  }

  Future<void> open(Widget page) async {
    HapticFeedback.selectionClick();
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    load();
  }

  Widget logo() => Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (var i = 0; i < 5; i++)
          Container(
            width: 54,
            height: 54,
            margin: const EdgeInsets.all(4),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: resc[i % 3],
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                    color: resc[i % 3].withValues(alpha: .35),
                    blurRadius: 14,
                    offset: const Offset(0, 4)),
              ],
            ),
            child: Text('GUIZO'[i],
                style:
                    const TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
          ),
      ]);

  Widget modetile(int m) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Material(
          color: card,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
              side: const BorderSide(color: edge)),
          child: InkWell(
            onTap: () => open(pagefor(m)),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(children: [
                modebox(m),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(names[m],
                            style: const TextStyle(
                                fontSize: 19, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 2),
                        Text(subs[m],
                            style: const TextStyle(
                                color: Colors.white54, fontSize: 13)),
                      ]),
                ),
                flame(m, endless[m], size: 34),
                const Icon(Icons.chevron_right_rounded, color: Colors.white38),
              ]),
            ),
          ),
        ),
      );

  Widget dailybtn() => Material(
        color: Colors.transparent,
        clipBehavior: Clip.antiAlias,
        borderRadius: BorderRadius.circular(22),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: const LinearGradient(
                colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)]),
          ),
          child: InkWell(
            onTap: () => open(const dailychallenge()),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(children: [
                const Row(children: [
                  Icon(Icons.event_available_rounded, size: 30),
                  SizedBox(width: 10),
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Daily Challenge',
                              style: TextStyle(
                                  fontSize: 20, fontWeight: FontWeight.w900)),
                          Text('One puzzle a day, same for everyone',
                              style: TextStyle(
                                  color: Colors.white70, fontSize: 13)),
                        ]),
                  ),
                  Icon(Icons.chevron_right_rounded, color: Colors.white70),
                ]),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                      color: Colors.black26,
                      borderRadius: BorderRadius.circular(16)),
                  child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        for (var m = 0; m < 3; m++) flame(m, dly[m], size: 38),
                      ]),
                ),
              ]),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => shell(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(actions: [
            IconButton(
                icon: const Icon(Icons.help_outline_rounded),
                onPressed: () => howto(context)),
          ]),
          body: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    logo(),
                    const SizedBox(height: 10),
                    const Text('Crack the code',
                        style: TextStyle(
                            color: Colors.white54,
                            letterSpacing: 3,
                            fontSize: 13)),
                    const SizedBox(height: 32),
                    for (var m = 0; m < 3; m++) modetile(m),
                    const SizedBox(height: 6),
                    dailybtn(),
                  ]),
            ),
          ),
        ),
      );
}
