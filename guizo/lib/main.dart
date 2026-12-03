import 'package:flutter/material.dart';
import 'homescreen.dart';
import 'logic.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await loadwords();
  runApp(
    MaterialApp(
      title: 'GUIZO',
      debugShowCheckedModeBanner: false,
      theme: themedata,
      home: const homescreen(),
    ),
  );
}
