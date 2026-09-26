import 'package:flutter/material.dart';

class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 40});
  final double size;

  @override
  Widget build(BuildContext context) => ClipOval(
        child: Image.asset('assets/logo.png', width: size, height: size,
            fit: BoxFit.contain, semanticLabel: 'SPNF'),
      );
}

class BrandWatermark extends StatelessWidget {
  const BrandWatermark({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
        fit: StackFit.expand,
        children: [
          child,
          IgnorePointer(
            child: ExcludeSemantics(
              child: Center(
                child: Opacity(opacity: 0.035,
                    child: AppLogo(size: MediaQuery.sizeOf(context).width * 0.65)),
              ),
            ),
          ),
        ],
      );
}
