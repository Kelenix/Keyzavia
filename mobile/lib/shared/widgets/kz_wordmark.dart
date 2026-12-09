import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// The "keyzavia." wordmark, adapted to the current brightness.
class KzWordmark extends StatelessWidget {
  const KzWordmark({super.key, this.height = 28});

  final double height;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return SvgPicture.asset(
      dark ? 'assets/branding/wordmark-dark.svg' : 'assets/branding/wordmark-light.svg',
      height: height,
      semanticsLabel: 'Keyzavia',
    );
  }
}
