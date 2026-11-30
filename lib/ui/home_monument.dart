import 'package:flutter/material.dart';

/// Tam ekran sahne. Hareketsiz durur; ekranı her kare yeniden çizmez.
class HomeMonument extends StatelessWidget {
  const HomeMonument({super.key, required this.label});

  final Widget label;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final cache = (width * MediaQuery.devicePixelRatioOf(context))
        .round()
        .clamp(480, 900)
        .toInt();
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          'assets/home/stage.jpg',
          fit: BoxFit.cover,
          cacheWidth: cache,
          filterQuality: FilterQuality.low,
          gaplessPlayback: true,
        ),
        Align(
          alignment: const Alignment(-0.08, 0.5),
          child: label,
        ),
      ],
    );
  }
}
