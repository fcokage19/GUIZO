import 'package:flutter/material.dart';
import 'board.dart';

class color extends StatelessWidget {
  final bool isdaily;
  final int tries;
  const color({super.key, this.isdaily = false, this.tries = 6});

  @override
  Widget build(BuildContext context) => board(
        mode: 1,
        colored: true,
        isdaily: isdaily,
        tries: tries,
        rows: [List.generate(6, (i) => '$i'), <String>[]],
      );
}
