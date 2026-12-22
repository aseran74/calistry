import 'package:flutter/material.dart';

class CalistryMark extends StatelessWidget {
  const CalistryMark({super.key, this.width = 168});

  final double width;

  @override
  Widget build(BuildContext context) {
    // Variante transparente de logo5, que incluye la cuadrícula en el fondo.
    return Image.asset(
      'assets/branding/logo3.png',
      width: width,
      height: width * 123 / 501,
      fit: BoxFit.contain,
      semanticLabel: 'Calistry',
    );
  }
}
