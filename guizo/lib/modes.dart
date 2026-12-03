import 'package:flutter/material.dart';
import 'color.dart';
import 'number.dart';
import 'word.dart';

Widget pagefor(int m, {bool isdaily = false, int tries = 6}) => switch (m) {
      0 => word(isdaily: isdaily, tries: tries),
      1 => color(isdaily: isdaily, tries: tries),
      _ => number(isdaily: isdaily, tries: tries),
    };
