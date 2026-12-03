import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

const int kLen = 5;
const int kTries = 6;
const kBg = Color(0xFF121214);
const kSurface = Color(0xFF1D1D21);
const kKey = Color(0xFF3A3A41);
const kExact = Color(0xFF3FA34D);
const kMisplaced = Color(0xFFC9A227);
const kWrong = Color(0xFF2A2A2F);
const kFb = [kWrong, kMisplaced, kExact]; // 0 wrong, 1 misplaced, 2 exact
const kPalette = [
  Color(0xFFE53935), // red
  Color(0xFF1E88E5), // blue
  Color(0xFF43A047), // green
  Color(0xFFFDD835), // yellow
  Color(0xFF8E24AA), // purple
  Color(0xFFFB8C00), // orange
];

final List<String> kWords =
    '''
about above actor admit adult after again agree ahead alarm album alert alive allow alone along angry apart apple
apply arena argue arise armor array aside asset avoid awake award aware basic beach beard begin being below bench
berry black blade blame blank blast blind block blood board boost booth brain brand brave bread break brick bride
brief bring broad brown brush build bunch burst buyer cable candy carry catch cause chain chair chalk charm chart
chase cheap check cheek cheer chess chest chief child chill claim class clean clear clerk click climb clock close
cloud coach coast color count court cover craft crash crazy cream crime cross crowd crown curve cycle daily dance
death delay depth dirty doubt dozen draft drama dream dress drink drive eager early earth eight elite empty enemy
enjoy enter equal error event every exact exist extra faith false fault fiber field fifth fight final first flame
flash fleet floor focus force frame fresh front fruit funny giant glass globe glory grace grade grain grand grant
grass great green group guard guess guest guide habit happy heart heavy hello horse hotel house human humor ideal
image imply index inner input issue joint judge juice knife known label large laser later laugh layer learn least
leave legal lemon level light limit lunch magic major maker march match maybe mayor media metal might minor mixed
model money month moral motor mount mouse mouth movie music nerve never newly night noise north novel nurse ocean
offer often order other ought paint panel paper party pasta pause peace phase phone photo piano piece pilot pitch
place plain plane plant plate point pound power press price pride prime print prior prize proof proud prove queen
quick quiet quite radio raise range rapid ratio reach react ready realm refer relax reply rider right river robot
rough round route royal rural scale scene scope score sense serve seven shade shake shape share sharp sheet shelf
shell shift shine shirt shock shoot short shown sight silly since skill sleep slide small smart smile smoke snake
solid solve sound south space spare speak speed spend spice split sport staff stage stair stand start state steak
steel stick still stock stone store storm story strip study stuff style sugar suite sunny super sweet swing table
taste teach thank their theme there these thick thing think third those three throw tiger tight title today tooth
topic total touch tough tower trace track trade trail train treat trend trial tribe trick truck truly trust truth
twice uncle under union unity until upper upset urban usage usual valid value video virus visit vital voice waste
watch water wheel where which while white whole whose woman world worry worth would write wrong young youth zebra
'''
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.length == kLen)
        .toList();

enum GameMode { word, color, digit }

extension GameModeX on GameMode {
  String get title =>
      const ['5-Letter Word', '5-Color Sequence', '5-Digit Code'][index];
  String get short => const ['Word', 'Color', 'Code'][index];
  IconData get icon => const [Icons.abc, Icons.palette, Icons.pin][index];
  String get blurb => const [
    'Guess the hidden word',
    'Crack the color sequence',
    'Crack the numeric code',
  ][index];
}

// ───────────────────────── Logic & persistence ─────────────────────────

String _two(int n) => n.toString().padLeft(2, '0');
String dateKey(DateTime d) => '${d.year}-${_two(d.month)}-${_two(d.day)}';
String get today => dateKey(DateTime.now());
String get yesterday {
  final n = DateTime.now();
  return dateKey(DateTime(n.year, n.month, n.day - 1));
}

bool same(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// 0 = wrong, 1 = misplaced, 2 = exact (duplicate-aware, Wordle rules).
List<int> evaluate(List<int> g, List<int> a) {
  final r = List<int>.filled(kLen, 0);
  final left = <int, int>{};
  for (var i = 0; i < kLen; i++) {
    if (g[i] == a[i]) {
      r[i] = 2;
    } else {
      left[a[i]] = (left[a[i]] ?? 0) + 1;
    }
  }
  for (var i = 0; i < kLen; i++) {
    if (r[i] == 2) continue;
    final c = left[g[i]] ?? 0;
    if (c > 0) {
      r[i] = 1;
      left[g[i]] = c - 1;
    }
  }
  return r;
}

class Stats {
  int played = 0, wins = 0, streak = 0, best = 0;
  String lastWin = '';
  int get winPct => played == 0 ? 0 : (wins * 100 / played).round();
  int effective(bool daily) =>
      !daily || lastWin == today || lastWin == yesterday ? streak : 0;
}

class Store {
  static late SharedPreferences p;
  static String _k(GameMode m, bool daily) => '${m.name}_${daily ? 'd' : 'e'}';

  static Stats load(GameMode m, bool daily) {
    final k = _k(m, daily);
    return Stats()
      ..played = p.getInt('$k.played') ?? 0
      ..wins = p.getInt('$k.wins') ?? 0
      ..streak = p.getInt('$k.streak') ?? 0
      ..best = p.getInt('$k.best') ?? 0
      ..lastWin = p.getString('$k.last') ?? '';
  }

  static Future<void> save(GameMode m, bool daily, Stats s) async {
    final k = _k(m, daily);
    await p.setInt('$k.played', s.played);
    await p.setInt('$k.wins', s.wins);
    await p.setInt('$k.streak', s.streak);
    await p.setInt('$k.best', s.best);
    await p.setString('$k.last', s.lastWin);
  }
}

List<int> generateAnswer(GameMode m, Random r) {
  switch (m) {
    case GameMode.word:
      return kWords[r.nextInt(kWords.length)].codeUnits
          .map((c) => c - 97)
          .toList();
    case GameMode.color:
      return List.generate(kLen, (_) => r.nextInt(kPalette.length));
    case GameMode.digit:
      return List.generate(kLen, (_) => r.nextInt(10));
  }
}

// ───────────────────────── App ─────────────────────────

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Store.p = await SharedPreferences.getInstance();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const GuizoApp());
}

class GuizoApp extends StatelessWidget {
  const GuizoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'GUIZO',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.dark,
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: kExact,
          brightness: Brightness.dark,
        ),
        scaffoldBackgroundColor: kBg,
        appBarTheme: const AppBarTheme(
          backgroundColor: kBg,
          elevation: 0,
          centerTitle: true,
          scrolledUnderElevation: 0,
        ),
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 28),
              const Text(
                'GUIZO',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 52,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 10,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Crack the code in six tries',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white54),
              ),
              const SizedBox(height: 34),
              for (final m in GameMode.values) _card(m),
              const Spacer(),
              TextButton.icon(
                onPressed: () => showHowTo(context),
                icon: const Icon(Icons.help_outline),
                label: const Text('How to play'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _card(GameMode m) {
    final streak = Store.load(m, true).effective(true);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Material(
        color: kSurface,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () async {
            HapticFeedback.selectionClick();
            await Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => GameScreen(mode: m)),
            );
            if (mounted) setState(() {});
          },
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Icon(m.icon, size: 38, color: kExact),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        m.title,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        m.blurb,
                        style: const TextStyle(color: Colors.white54),
                      ),
                    ],
                  ),
                ),
                if (streak > 0)
                  Text('🔥 $streak  ', style: const TextStyle(fontSize: 16)),
                const Icon(Icons.chevron_right, color: Colors.white38),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ───────────────────────── Game screen ─────────────────────────

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.mode});
  final GameMode mode;
  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  GameMode get mode => widget.mode;
  bool daily = true;
  late List<int> answer;
  List<List<int>> guesses = [];
  List<int> cur = [];
  int status = 0; // 0 playing, 1 won, 2 lost

  @override
  void initState() {
    super.initState();
    _start();
  }

  void _start() {
    guesses = [];
    cur = [];
    status = 0;
    if (daily) {
      final seed =
          int.parse(today.replaceAll('-', '')) * 31 + mode.index * 7919;
      answer = generateAnswer(mode, Random(seed));
      final raw = Store.p.getString('state_${mode.name}');
      if (raw != null) {
        try {
          final j = jsonDecode(raw) as Map<String, dynamic>;
          if (j['date'] == today) {
            guesses = (j['g'] as List)
                .map((e) => (e as List).cast<int>())
                .toList();
            _updateStatus();
          }
        } catch (_) {}
      }
    } else {
      answer = generateAnswer(mode, Random());
    }
  }

  void _updateStatus() {
    if (guesses.isNotEmpty && same(guesses.last, answer)) {
      status = 1;
    } else if (guesses.length >= kTries) {
      status = 2;
    } else {
      status = 0;
    }
  }

  void _toast(String msg) {
    final m = ScaffoldMessenger.of(context);
    m.hideCurrentSnackBar();
    m.showSnackBar(
      SnackBar(
        content: Text(msg),
        duration: const Duration(milliseconds: 1300),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _tap(int v) {
    if (status != 0 || cur.length >= kLen) return;
    HapticFeedback.selectionClick();
    setState(() => cur.add(v));
  }

  void _del() {
    if (status != 0 || cur.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() => cur.removeLast());
  }

  void _submit() {
    if (status != 0) return;
    if (cur.length < kLen) {
      HapticFeedback.mediumImpact();
      _toast('Fill all $kLen slots first');
      return;
    }
    setState(() {
      guesses.add(List.of(cur));
      cur = [];
      _updateStatus();
    });
    if (daily) {
      Store.p.setString(
        'state_${mode.name}',
        jsonEncode({'date': today, 'g': guesses}),
      );
    }
    if (status == 0) {
      HapticFeedback.lightImpact();
    } else {
      status == 1 ? HapticFeedback.heavyImpact() : HapticFeedback.vibrate();
      _record();
    }
  }

  Future<void> _record() async {
    final won = status == 1;
    final s = Store.load(mode, daily);
    s.played++;
    if (won) {
      s.wins++;
      if (daily) {
        s.streak = s.lastWin == yesterday ? s.streak + 1 : 1;
        s.lastWin = today;
      } else {
        s.streak++;
      }
      s.best = max(s.best, s.streak);
    } else {
      s.streak = 0;
    }
    await Store.save(mode, daily, s);
    await Future.delayed(const Duration(milliseconds: 700));
    if (mounted) showStats(context, mode);
  }

  String _shareText() {
    final b = StringBuffer(
      'GUIZO ${mode.short} ${daily ? today : 'Endless'} ${status == 1 ? guesses.length : 'X'}/$kTries\n\n',
    );
    for (final g in guesses) {
      b.writeln(
        evaluate(g, answer).map((e) => const ['⬛', '🟨', '🟩'][e]).join(),
      );
    }
    return b.toString().trim();
  }

  Future<void> _share() async {
    HapticFeedback.selectionClick();
    await Clipboard.setData(ClipboardData(text: _shareText()));
    if (mounted) _toast('Result copied to clipboard');
  }

  Map<int, int> _keyStatus() {
    final m = <int, int>{};
    for (final g in guesses) {
      final f = evaluate(g, answer);
      for (var i = 0; i < kLen; i++) {
        m[g[i]] = max(m[g[i]] ?? 0, f[i]);
      }
    }
    return m;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          mode.title,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.help_outline),
            onPressed: () => showHowTo(context),
          ),
          IconButton(
            icon: const Icon(Icons.bar_chart),
            onPressed: () => showStats(context, mode),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: true,
                    label: Text('Daily'),
                    icon: Icon(Icons.today),
                  ),
                  ButtonSegment(
                    value: false,
                    label: Text('Endless'),
                    icon: Icon(Icons.all_inclusive),
                  ),
                ],
                selected: {daily},
                onSelectionChanged: (s) {
                  HapticFeedback.selectionClick();
                  setState(() {
                    daily = s.first;
                    _start();
                  });
                },
              ),
            ),
            Expanded(
              child: Center(
                child: FittedBox(fit: BoxFit.scaleDown, child: _grid()),
              ),
            ),
            status == 0 ? _keyboard() : _result(),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  Widget _grid() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var r = 0; r < kTries; r++)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [for (var c = 0; c < kLen; c++) _tile(r, c)],
          ),
      ],
    );
  }

  Widget _tile(int r, int c) {
    if (r < guesses.length) {
      return Tile(
        mode: mode,
        v: guesses[r][c],
        fb: evaluate(guesses[r], answer)[c],
      );
    }
    if (r == guesses.length && status == 0 && c < cur.length) {
      return Tile(mode: mode, v: cur[c]);
    }
    return Tile(mode: mode);
  }

  Widget _result() {
    final won = status == 1;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            won ? 'Solved in ${guesses.length}/$kTries 🎉' : 'Out of tries',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          if (!won)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final v in answer)
                    Tile(mode: mode, v: v, fb: 2, size: 44),
                ],
              ),
            ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              FilledButton.icon(
                onPressed: _share,
                icon: const Icon(Icons.ios_share),
                label: const Text('Share'),
              ),
              if (!daily)
                OutlinedButton.icon(
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    setState(_start);
                  },
                  icon: const Icon(Icons.refresh),
                  label: const Text('Play again'),
                )
              else
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'New puzzle tomorrow',
                    style: TextStyle(color: Colors.white54),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Keyboards ──

  Color _kc(int? s) => s == null ? kKey : kFb[s];

  Widget _btn({
    required Widget child,
    required VoidCallback onTap,
    Color color = kKey,
    int flex = 1,
    double h = 54,
  }) {
    return Expanded(
      flex: flex,
      child: Padding(
        padding: const EdgeInsets.all(2.5),
        child: Material(
          color: color,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: onTap,
            child: SizedBox(
              height: h,
              child: Center(child: child),
            ),
          ),
        ),
      ),
    );
  }

  Widget _enter({int flex = 1, double h = 54}) => _btn(
    flex: flex,
    h: h,
    color: kExact,
    onTap: _submit,
    child: const Text(
      'ENTER',
      style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
    ),
  );

  Widget _backspace({int flex = 1, double h = 54}) => _btn(
    flex: flex,
    h: h,
    onTap: _del,
    child: const Icon(Icons.backspace_outlined, size: 20),
  );

  Widget _keyboard() {
    final st = _keyStatus();
    switch (mode) {
      case GameMode.word:
        Widget letter(String ch) {
          final v = ch.codeUnitAt(0) - 97;
          return _btn(
            flex: 2,
            color: _kc(st[v]),
            onTap: () => _tap(v),
            child: Text(
              ch.toUpperCase(),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          );
        }
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [for (final c in 'qwertyuiop'.split('')) letter(c)],
              ),
              Row(
                children: [
                  const Spacer(flex: 1),
                  for (final c in 'asdfghjkl'.split('')) letter(c),
                  const Spacer(flex: 1),
                ],
              ),
              Row(
                children: [
                  _enter(flex: 3),
                  for (final c in 'zxcvbnm'.split('')) letter(c),
                  _backspace(flex: 3),
                ],
              ),
            ],
          ),
        );
      case GameMode.color:
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  for (var i = 0; i < kPalette.length; i++)
                    _btn(
                      h: 58,
                      color: kPalette[i].withValues(
                        alpha: st[i] == 0 ? .22 : 1,
                      ),
                      onTap: () => _tap(i),
                      child: st[i] == null || st[i] == 0
                          ? const SizedBox.shrink()
                          : Icon(
                              st[i] == 2 ? Icons.check : Icons.swap_horiz,
                              color: Colors.white,
                              size: 22,
                            ),
                    ),
                ],
              ),
              Row(children: [_backspace(h: 50), _enter(flex: 2, h: 50)]),
            ],
          ),
        );
      case GameMode.digit:
        Widget num(int d) => _btn(
          h: 56,
          color: _kc(st[d]),
          onTap: () => _tap(d),
          child: Text(
            '$d',
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
        );
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 44),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final row in const [
                [1, 2, 3],
                [4, 5, 6],
                [7, 8, 9],
              ])
                Row(children: [for (final d in row) num(d)]),
              Row(children: [_backspace(h: 56), num(0), _enter(h: 56)]),
            ],
          ),
        );
    }
  }
}

// ───────────────────────── Tile ─────────────────────────

const _ts = TextStyle(
  fontSize: 26,
  fontWeight: FontWeight.w800,
  color: Colors.white,
);

class Tile extends StatelessWidget {
  const Tile({super.key, required this.mode, this.v, this.fb, this.size = 56});
  final GameMode mode;
  final int? v;
  final int? fb;
  final double size;

  @override
  Widget build(BuildContext context) {
    final rev = fb != null;
    Color bg = Colors.transparent;
    Color border = v == null
        ? const Color(0xFF3A3A40)
        : const Color(0xFF85858D);
    if (mode == GameMode.color) {
      if (v != null) bg = kPalette[v!];
      if (rev) border = kFb[fb!];
    } else if (rev) {
      bg = kFb[fb!];
      border = kFb[fb!];
    }
    Widget? child;
    if (v != null) {
      if (mode == GameMode.word)
        child = Text(String.fromCharCode(v! + 65), style: _ts);
      if (mode == GameMode.digit) child = Text('$v', style: _ts);
      if (mode == GameMode.color && rev) {
        child = Container(
          width: size * .43,
          height: size * .43,
          decoration: BoxDecoration(color: kFb[fb!], shape: BoxShape.circle),
          child: Icon(
            fb == 2 ? Icons.check : (fb == 1 ? Icons.swap_horiz : Icons.close),
            size: size * .3,
            color: Colors.white,
          ),
        );
      }
    }
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      width: size,
      height: size,
      margin: const EdgeInsets.all(3),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: border, width: rev ? 3 : 2),
      ),
      child: child,
    );
  }
}

// ───────────────────────── Modals ─────────────────────────

void showStats(BuildContext context, GameMode m) {
  Widget row(String l, String v) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(l, style: const TextStyle(color: Colors.white60)),
        Text(v, style: const TextStyle(fontWeight: FontWeight.bold)),
      ],
    ),
  );
  Widget block(String title, bool daily) {
    final s = Store.load(m, daily);
    return Expanded(
      child: Column(
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          row('Played', '${s.played}'),
          row('Win %', '${s.winPct}'),
          row('Streak', '${s.effective(daily)}'),
          row('Best', '${s.best}'),
        ],
      ),
    );
  }

  showDialog(
    context: context,
    builder: (_) => AlertDialog(
      backgroundColor: kSurface,
      title: Text('${m.title} stats'),
      content: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          block('Daily', true),
          const SizedBox(width: 20),
          block('Endless', false),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    ),
  );
}

void showHowTo(BuildContext context) {
  Widget sample(Color c, String t, String d) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      children: [
        Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: c,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(t, style: const TextStyle(fontWeight: FontWeight.w800)),
        ),
        const SizedBox(width: 12),
        Expanded(child: Text(d)),
      ],
    ),
  );
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: kSurface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (_) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 22, 24, 16),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'How to play',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 12),
              Text(
                'Crack the hidden $kLen-slot answer in $kTries tries. After each guess, every slot is marked:',
              ),
              const SizedBox(height: 10),
              sample(kExact, 'A', 'Right item, right spot'),
              sample(kMisplaced, 'B', 'Right item, wrong spot'),
              sample(kWrong, 'C', 'Not in the answer (or no copies left)'),
              const SizedBox(height: 12),
              const Text(
                '• Word: type a 5-letter word.\n'
                '• Color: pick from 6 colors; repeats are allowed.\n'
                '• Code: use digits 0–9; repeats are allowed.\n'
                '• Daily: one puzzle per day, same for everyone.\n'
                '• Endless: unlimited practice rounds.\n'
                '• Share copies an emoji grid of your result.',
                style: TextStyle(height: 1.5, color: Colors.white70),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Got it'),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
