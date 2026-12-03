import 'package:flutter/material.dart';
import 'theme.dart';

const flamecolors = <List<Color>>[
  [Colors.yellow, Colors.orange, Colors.deepOrange],
  [
    Colors.red,
    Colors.orange,
    Colors.yellow,
    Colors.green,
    Colors.cyan,
    Colors.purple
  ],
  [Colors.lightBlueAccent, Colors.blue, Color(0xFF1E40AF)],
];

class shell extends StatelessWidget {
  final Widget child;
  const shell({super.key, required this.child});

  @override
  Widget build(BuildContext context) => Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0B1230), bg, Color(0xFF150B2E)],
          ),
        ),
        child: child,
      );
}

Widget flame(int m, int streak, {double size = 26}) {
  final lit = streak > 0;
  final List<Color> colors =
      lit ? flamecolors[m] : const [Colors.grey, Colors.grey];
  return Row(mainAxisSize: MainAxisSize.min, children: [
    ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (r) => LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: colors)
          .createShader(r),
      child: Icon(Icons.local_fire_department_rounded, size: size),
    ),
    Text('$streak',
        style: TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: size * .6,
            color: lit ? Colors.white : Colors.grey)),
  ]);
}

Widget modebox(int m, {double size = 52}) => Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: modecolors[m].withValues(alpha: .15),
        borderRadius: BorderRadius.circular(size * .32),
        border: Border.all(color: modecolors[m].withValues(alpha: .4)),
      ),
      child: Icon(modeicons[m], size: size * .52, color: modecolors[m]),
    );

Widget badge(int r, double s) => Container(
      width: s,
      height: s,
      alignment: Alignment.center,
      decoration: BoxDecoration(
          color: resc[r],
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white)),
      child: Icon(resicons[r], size: s * .7, color: Colors.white),
    );

Widget legend(Color c, IconData i, String t) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(children: [
        Container(
          width: 24,
          height: 24,
          decoration:
              BoxDecoration(color: c, borderRadius: BorderRadius.circular(7)),
          child: Icon(i, size: 16, color: Colors.white),
        ),
        const SizedBox(width: 10),
        Expanded(child: Text(t)),
      ]),
    );

void howto(BuildContext c) => showDialog(
    context: c,
    builder: (d) => AlertDialog(
          backgroundColor: card,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: const Text('How to Play',
              style: TextStyle(fontWeight: FontWeight.w900)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: Text('Crack the secret 5-symbol code.'),
              ),
              legend(resc[0], resicons[0], 'Right symbol, right spot'),
              legend(resc[1], resicons[1], 'Right symbol, wrong spot'),
              legend(resc[2], resicons[2], 'Not in the code'),
              const SizedBox(height: 8),
              const Text(
                  'Word: real 5-letter words only.\nColor & Number: symbols can repeat.\n'
                  'Endless: 6 guesses.\nDaily: same puzzle for everyone; guesses set by difficulty.',
                  style: TextStyle(height: 1.4)),
              const SizedBox(height: 10),
              Row(children: [
                flame(0, 1, size: 22),
                const SizedBox(width: 6),
                const Expanded(child: Text('Win to build your streak!')),
              ]),
            ],
          ),
          actions: [
            FilledButton(
                onPressed: () => Navigator.pop(d), child: const Text('Got it')),
          ],
        ));
