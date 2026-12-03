import 'dart:math';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/services.dart';

const diffs = {'Easy': 10, 'Medium': 7, 'Hard': 5, 'Extreme': 4};

final words = ('about above actor adult after again alarm alive angry apple arena baker beach begin black blame '
        'blind block blood board brain brave bread brick bring brown build candy chair chart cheap check chest child '
        'clean clear climb clock cloud coach count cover craft cream crown dance dream dress drink drive earth empty '
        'enjoy event every faith field fight flame floor focus fresh fruit ghost giant glass grace grape green group '
        'guess guide happy heart heavy horse house image juice knife large laugh learn light lucky lunch magic match '
        'money mouse movie music night noise ocean paint paper party peace phone piano pilot place plane plant plate '
        'point power pride queen quick quiet radio river robot round royal scene sheep shirt sleep small smile smoke '
        'snake sound space speed stone storm sugar sweet table tiger toast tooth touch tower train trust water white '
        'world youth')
    .toUpperCase()
    .split(' ');
final Set<String> wordset = {
  for (final w in words) w.trim().toUpperCase(),
};
Future<void> loadwords() async {
  final raw = await rootBundle.loadString('assets/words.txt');
  for (final line in raw.split(RegExp(r'\r?\n'))) {
    final word = line.trim().toUpperCase();
    if (word.length == 5) {
      wordset.add(word);
    }
  }
  for (final w in words) {
    wordset.add(w.trim().toUpperCase());
  }
}

String dkey(DateTime d) =>
    '${d.year}${d.month.toString().padLeft(2, '0')}${d.day.toString().padLeft(2, '0')}';
String today() => dkey(DateTime.now());
Random dailyrnd(int m) => Random(int.parse(today()) * 10 + m);
List<String> secretfor(int m, Random r) => m == 0
    ? words[r.nextInt(words.length)].split('')
    : List.generate(5, (_) => '${r.nextInt(m == 1 ? 6 : 10)}');

List<int> evaluate(List<String> g, List<String> s) {
  final r = List.filled(5, 2), left = <String, int>{};
  for (var i = 0; i < 5; i++) {
    if (g[i] == s[i]) {
      r[i] = 0;
    } else {
      left[s[i]] = (left[s[i]] ?? 0) + 1;
    }
  }
  for (var i = 0; i < 5; i++) {
    if (r[i] != 0 && (left[g[i]] ?? 0) > 0) {
      r[i] = 1;
      left[g[i]] = left[g[i]]! - 1;
    }
  }
  return r;
}

Future<int> endlessstreak(int m) async =>
    (await SharedPreferences.getInstance()).getInt('e_$m') ?? 0;

Future<int> dailystreak(int m) async {
  final p = await SharedPreferences.getInstance(), last = p.getString('dl_$m');
  final ok = last == today() ||
      last == dkey(DateTime.now().subtract(const Duration(days: 1)));
  return ok ? (p.getInt('ds_$m') ?? 0) : 0;
}

({int max, List<String> g})? dailyrec(SharedPreferences p, int m) {
  final s = p.getString('dg_$m')?.split('|');
  if (s == null || s.length != 3 || s[0] != today()) return null;
  return (
    max: int.parse(s[1]),
    g: s[2].split(',').where((e) => e.length == 5).toList()
  );
}
