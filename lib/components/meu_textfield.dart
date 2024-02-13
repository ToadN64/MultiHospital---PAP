import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class MeuTextField extends StatelessWidget {
  final controller;
  final String pedido;
  final bool Textesconde;

  const MeuTextField({
    super.key,
    required this.controller,
    required this.pedido,
    required this.Textesconde,
  });
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 25.0),
      child: SizedBox(
        width: 600, // Defina a largura máxima que você deseja aqui
        child: TextField(
          controller: controller,
          obscureText: Textesconde,
          decoration: InputDecoration(
            enabledBorder: const OutlineInputBorder(
                borderSide: BorderSide(color: Color.fromARGB(255, 8, 0, 255))),
            focusedBorder: const OutlineInputBorder(
                borderSide: BorderSide(color: Color.fromARGB(255, 8, 0, 255))),
            fillColor: Colors.white,
            filled: true,
            hintText: pedido,
          ),
        ),
      ),
    );
  }
}
class MeuTextFieldNumerico extends StatefulWidget {
  final TextEditingController controller;
  const MeuTextFieldNumerico({
    Key? key,
    required this.controller,
  }) : super(key: key);

  @override
  _MeuTextFieldNumericoState createState() => _MeuTextFieldNumericoState();
}

class _MeuTextFieldNumericoState extends State<MeuTextFieldNumerico> {
  final int maxLength = 10;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 25.0),
      child: Stack(
        alignment: Alignment.bottomRight,
        children: <Widget>[
          SizedBox(
            width: 600, // Defina a largura máxima que você deseja aqui
            child: TextField(
              controller: widget.controller,
              maxLength: maxLength,
              keyboardType: TextInputType.number, // Teclado numérico
              inputFormatters: <TextInputFormatter>[
                FilteringTextInputFormatter.digitsOnly // Aceita apenas números
              ], // Formato de entrada
              decoration: const InputDecoration(
                enabledBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: Color.fromARGB(255, 8, 0, 255))),
                focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: Color.fromARGB(255, 8, 0, 255))),
                fillColor: Colors.white,
                filled: true,
                hintText: "NIF",
                counterText: '', // Esconde o contador padrão
              ),
              onChanged: (value) {
                setState(() {}); // Atualiza o estado para refletir a mudança no contador
              },
            ),
          ),
          Text(
            '${widget.controller.text.length}/$maxLength', // Mostra o contador personalizado
            style: const TextStyle(color: Color.fromARGB(255, 158, 158, 158)),
          ),
        ],
      ),
    );
  }
}


