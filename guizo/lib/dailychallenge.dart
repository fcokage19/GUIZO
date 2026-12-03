import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'logic.dart';
import 'modes.dart';
import 'theme.dart';
import 'widgets.dart';

class dailychallenge extends StatefulWidget {
  const dailychallenge({super.key});
  @override
  State<dailychallenge> createState() => dailychallengestate();
}

class dailychallengestate extends State<dailychallenge> {
  int tries = 7;
  final streaks = [0, 0, 0], maxes = [7, 7, 7], status = ['', '', ''];

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    for (var m = 0; m < 3; m++) {
      streaks[m] = await dailystreak(m);
      final rec = dailyrec(p, m);
      if (rec == null) {
        status[m] = '';
        continue;
      }
      maxes[m] = rec.max;
      status[m] =
          rec.g.isNotEmpty && rec.g.last == secretfor(m, dailyrnd(m)).join()
              ? 'won'
              : rec.g.length >= rec.max
                  ? 'lost'
                  : 'play';
    }
    if (mounted) setState(() {});
  }

  Widget row(int m) {
    final s = status[m], g = s == '' ? tries : maxes[m];
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
            color: s == 'won'
                ? resc[0]
                : s == 'lost'
                    ? Colors.white12
                    : edge,
            width: s == 'won' ? 1.5 : 1),
      ),
      child: Row(children: [
        flame(m, streaks[m], size: 40),
        const SizedBox(width: 16),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(modeicons[m], size: 20, color: modecolors[m]),
              const SizedBox(width: 6),
              Text(names[m],
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w800)),
            ]),
            const SizedBox(height: 2),
            Text(
                s == 'won'
                    ? 'Won today ✓'
                    : s == 'lost'
                        ? 'Lost today ✕'
                        : '$g guesses',
                style: TextStyle(
                    color: s == 'won' ? resc[0] : Colors.white54,
                    fontWeight: FontWeight.w600)),
          ]),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14))),
          onPressed: () async {
            HapticFeedback.selectionClick();
            await Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => pagefor(m, isdaily: true, tries: g)));
            load();
          },
          child: Text(s == 'won' || s == 'lost'
              ? 'View'
              : s == 'play'
                  ? 'Resume'
                  : 'Play'),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) => shell(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
              title: const Text('Daily Challenge',
                  style: TextStyle(fontWeight: FontWeight.w800))),
          body: ListView(padding: const EdgeInsets.all(20), children: [
            const Text('DIFFICULTY',
                style: TextStyle(
                    color: Colors.white54, letterSpacing: 2, fontSize: 12)),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final e in diffs.entries)
                ChoiceChip(
                  label: Text('${e.key}'),
                  selected: tries == e.value,
                  showCheckmark: false,
                  selectedColor: accent,
                  backgroundColor: card,
                  side: const BorderSide(color: edge),
                  labelStyle: const TextStyle(fontWeight: FontWeight.w700),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  onSelected: (_) {
                    HapticFeedback.selectionClick();
                    setState(() => tries = e.value);
                  },
                ),
            ]),
            const SizedBox(height: 22),
            for (var m = 0; m < 3; m++) row(m),
          ]),
        ),
      );
}
