import 'package:flutter/material.dart';

/// Temiz Türkiye macera sahnesi. Mockup UI içermez; hafif decode.
class HomeMonument extends StatelessWidget {
  const HomeMonument({super.key, this.label});

  final Widget? label;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final cache = (width * MediaQuery.devicePixelRatioOf(context))
        .round()
        .clamp(360, 720)
        .toInt();
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          'assets/home/stage.jpg',
          fit: BoxFit.cover,
          alignment: const Alignment(0, -0.1),
          cacheWidth: cache,
          filterQuality: FilterQuality.low,
          gaplessPlayback: true,
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0x6609121F),
                Color(0x14000000),
                Color(0x00000000),
                Color(0x5509121F),
                Color(0xBB07101C),
              ],
              stops: [0, 0.18, 0.48, 0.76, 1],
            ),
          ),
        ),
        if (label != null)
          Align(
            alignment: const Alignment(-0.08, 0.5),
            child: label,
          ),
      ],
    );
  }
}
