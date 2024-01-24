import 'package:flutter/material.dart';

class MeuButao extends StatelessWidget {
  final Function()? onTap;
  final String textoBotao;

  const MeuButao({
    super.key,
    required this.textoBotao,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 25.0),
      child: SizedBox(
        width: 600, // A mesma largura que o TextField
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(25),
            decoration: BoxDecoration(
              color: const Color.fromARGB(255, 0, 153, 255),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: Text(
                textoBotao,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

