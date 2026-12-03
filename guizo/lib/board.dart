import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'logic.dart';
import 'theme.dart';
import 'widgets.dart';

class board extends StatefulWidget {
  final int mode, tries;
  final bool isdaily, colored;
  final List<List<String>> rows;
  const board(
      {super.key,
      required this.mode,
      required this.rows,
      required this.colored,
      this.isdaily = false,
      this.tries = 6});
  @override
  State<board> createState() => boardstate();
}

class boardstate extends State<board> {
  late List<String> secret;
  late int limit;
  final guesses = <List<String>>[], results = <List<int>>[];
  List<String> cur = [];
  int streak = 0;
  bool over = false, won = false;

  @override
  void initState() {
    super.initState();
    limit = widget.tries;
    secret = secretfor(
        widget.mode, widget.isdaily ? dailyrnd(widget.mode) : Random());
    setup();
  }

  Future<void> setup() async {
    final p = await SharedPreferences.getInstance();
    streak = widget.isdaily
        ? await dailystreak(widget.mode)
        : await endlessstreak(widget.mode);
    final rec = widget.isdaily ? dailyrec(p, widget.mode) : null;
    if (rec != null) {
      limit = rec.max;
      for (final g in rec.g) {
        final t = g.split('');
        guesses.add(t);
        results.add(evaluate(t, secret));
      }
      won = results.isNotEmpty && results.last.every((e) => e == 0);
      over = won || guesses.length >= limit;
    }
    if (!mounted) return;
    setState(() {});
    if (over) Future.delayed(Duration.zero, showend);
  }

  void press(String k) {
    if (over) return;
    HapticFeedback.selectionClick();
    if (k == 'ENTER') return submit();
    setState(() {
      if (k == 'BACK') {
        if (cur.isNotEmpty) cur.removeLast();
      } else if (cur.length < 5) {
        cur.add(k);
      }
    });
  }

  void submit() {
    if (cur.length < 5 || (widget.mode == 0 && !wordset.contains(cur.join()))) {
      HapticFeedback.vibrate();
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(
            content: Text(
                cur.length < 5 ? 'Not enough symbols' : 'Not in word list'),
            duration: const Duration(milliseconds: 1100)));
      return;
    }
    final g = List<String>.from(cur), r = evaluate(g, secret);
    final w = r.every((e) => e == 0), fin = w || guesses.length + 1 >= limit;
    HapticFeedback.lightImpact();
    setState(() {
      guesses.add(g);
      results.add(r);
      cur = [];
      over = fin;
      won = w;
    });
    if (widget.isdaily) {
      SharedPreferences.getInstance().then((p) => p.setString(
          'dg_${widget.mode}',
          '${today()}|$limit|${guesses.map((e) => e.join()).join(',')}'));
    }
    if (fin) finalize();
  }

  Future<void> finalize() async {
    final p = await SharedPreferences.getInstance(), m = widget.mode;
    if (widget.isdaily) {
      final s = won ? await dailystreak(m) + 1 : 0;
      await p.setInt('ds_$m', s);
      if (won) await p.setString('dl_$m', today());
      streak = s;
    } else {
      streak = won ? streak + 1 : 0;
      await p.setInt('e_$m', streak);
    }
    (won ? HapticFeedback.heavyImpact : HapticFeedback.vibrate)();
    await Future.delayed(const Duration(milliseconds: 500));
    if (mounted) {
      setState(() {});
      showend();
    }
  }

  void reset() => setState(() {
        secret = secretfor(widget.mode, Random());
        guesses.clear();
        results.clear();
        cur = [];
        over = false;
        won = false;
      });

  void share() {
    final t =
        'GUIZO ${names[widget.mode]} ${widget.isdaily ? today() : 'Endless'} ${won ? guesses.length : 'X'}/$limit';
    Clipboard.setData(ClipboardData(
        text:
            '$t\n\n${results.map((r) => r.map((e) => resemoji[e]).join()).join('\n')}'));
    HapticFeedback.mediumImpact();
  }

  void showend() {
    if (!mounted) return;
    var copied = false;
    showDialog(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          backgroundColor: card,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
          title: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(
                won
                    ? Icons.emoji_events_rounded
                    : Icons.sentiment_dissatisfied_rounded,
                size: 46,
                color: won ? const Color(0xFFFBBF24) : Colors.white54),
            const SizedBox(height: 8),
            Text(won ? 'You Won!' : 'Game Over',
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w900)),
          ]),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('SECRET',
                style: TextStyle(
                    color: Colors.white54, fontSize: 12, letterSpacing: 2)),
            const SizedBox(height: 10),
            widget.colored
                ? Row(mainAxisSize: MainAxisSize.min, children: [
                    for (final s in secret)
                      Container(
                        width: 34,
                        height: 34,
                        margin: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                            color: palette[int.parse(s)],
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2)),
                      ),
                  ])
                : Text(secret.join(),
                    style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 6)),
            const SizedBox(height: 16),
            flame(widget.mode, streak, size: 40),
          ]),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            TextButton.icon(
              onPressed: () {
                share();
                set(() => copied = true);
              },
              icon:
                  Icon(copied ? Icons.check_rounded : Icons.ios_share_rounded),
              label: Text(copied ? 'Copied!' : 'Share'),
            ),
            if (!widget.isdaily)
              FilledButton(
                onPressed: () {
                  Navigator.pop(c);
                  reset();
                },
                child: const Text('Play Again'),
              ),
            TextButton(
              onPressed: () {
                Navigator.pop(c);
                Navigator.pop(context);
              },
              child: const Text('Back'),
            ),
          ],
        ),
      ),
    );
  }

  Widget tile(int i, int j, double s) {
    String? v;
    int? r;
    if (i < guesses.length) {
      v = guesses[i][j];
      r = results[i][j];
    } else if (i == guesses.length && j < cur.length) {
      v = cur[j];
    }
    final col = widget.colored;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.all(3),
      width: s,
      height: s,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: v == null
            ? card
            : col
                ? palette[int.parse(v)]
                : r != null
                    ? resc[r]
                    : edge,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: r != null
                ? (col ? Colors.white24 : resc[r])
                : v != null
                    ? Colors.white54
                    : edge,
            width: 2),
        boxShadow: r != null && !col
            ? [
                BoxShadow(
                    color: resc[r].withValues(alpha: .3),
                    blurRadius: 8,
                    offset: const Offset(0, 2))
              ]
            : null,
      ),
      child: v == null
          ? null
          : col
              ? (r == null ? null : badge(r, s * .45))
              : Text(v,
                  style:
                      TextStyle(fontSize: s * .5, fontWeight: FontWeight.w800)),
    );
  }

  Widget keyw(String k, Map<String, int> ks) {
    final sp = k == 'ENTER' || k == 'BACK',
        col = widget.colored && !sp,
        r = ks[k];
    final bg = sp
        ? const Color(0xFF475569)
        : col
            ? palette[int.parse(k)]
            : r != null
                ? resc[r]
                : const Color(0xFF2B3A5C);
    return Expanded(
      flex: sp ? 3 : 2,
      child: Padding(
        padding: const EdgeInsets.all(2.5),
        child: Material(
          color: bg,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => press(k),
            child: SizedBox(
              height: 54,
              child: Stack(alignment: Alignment.center, children: [
                if (sp)
                  Icon(
                      k == 'ENTER'
                          ? Icons.keyboard_return_rounded
                          : Icons.backspace_outlined,
                      size: 22)
                else if (!col)
                  Text(k,
                      style: const TextStyle(
                          fontWeight: FontWeight.w800, fontSize: 16)),
                if (col && r != null)
                  Positioned(top: 3, right: 3, child: badge(r, 16)),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ks = <String, int>{};
    for (var i = 0; i < guesses.length; i++) {
      for (var j = 0; j < 5; j++) {
        final c = guesses[i][j], r = results[i][j], p = ks[c];
        if (p == null || r < p) ks[c] = r;
      }
    }
    final rows = widget.rows;
    return shell(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(
              widget.isdaily
                  ? '${names[widget.mode]} Daily · $limit'
                  : '${names[widget.mode]} Endless',
              style:
                  const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
          actions: [
            if (over)
              IconButton(
                  icon: const Icon(Icons.emoji_events_outlined),
                  onPressed: showend),
            flame(widget.mode, streak),
            IconButton(
                icon: const Icon(Icons.help_outline_rounded),
                onPressed: () => howto(context)),
          ],
        ),
        body: SafeArea(
          child: Column(children: [
            Expanded(
              child: LayoutBuilder(builder: (c, box) {
                final s = max(
                    20.0,
                    min(min((box.maxWidth - 32) / 5, box.maxHeight / limit) - 8,
                        62.0));
                return Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < limit; i++)
                      Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            for (var j = 0; j < 5; j++) tile(i, j, s)
                          ]),
                  ],
                );
              }),
            ),
            Container(
              margin: const EdgeInsets.fromLTRB(6, 6, 6, 8),
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                  color: Colors.black26,
                  borderRadius: BorderRadius.circular(18)),
              child: Column(children: [
                for (var i = 0; i < rows.length; i++)
                  Row(children: [
                    if (i == rows.length - 1) keyw('ENTER', ks),
                    for (final k in rows[i]) keyw(k, ks),
                    if (i == rows.length - 1) keyw('BACK', ks),
                  ]),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
