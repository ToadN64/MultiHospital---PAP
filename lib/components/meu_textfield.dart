import 'package:dr_amigo/functions/nif_validator.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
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
        width: 600,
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
class MeuTextEmail extends StatelessWidget {
  final controller;
  final String pedido;
  final bool Textesconde;

  const MeuTextEmail({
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
        width: 600,
        child: TextField(
          controller: controller,
          obscureText: Textesconde,
          onChanged: (text) {
            controller.text = text.toLowerCase();
            controller.selection = TextSelection.fromPosition(TextPosition(offset: controller.text.length));
          },
          keyboardType: TextInputType.emailAddress, // Adicionado para melhor suporte ao email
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
  final int maxLength = 9;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 25.0),
      child: Stack(
        alignment: Alignment.bottomRight,
        children: <Widget>[
          SizedBox(
            width: 600,
            child: TextField(
              controller: widget.controller,
              maxLength: maxLength,
              keyboardType: TextInputType.number,
              inputFormatters: <TextInputFormatter>[
                FilteringTextInputFormatter.digitsOnly
              ],
              decoration: const InputDecoration(
                enabledBorder: OutlineInputBorder(
                    borderSide:
                        BorderSide(color: Color.fromARGB(255, 8, 0, 255))),
                focusedBorder: OutlineInputBorder(
                    borderSide:
                        BorderSide(color: Color.fromARGB(255, 8, 0, 255))),
                fillColor: Colors.white,
                filled: true,
                hintText: "NIF",
                counterText: '',
              ),
              onChanged: (value) {
                if (!isValidNIF(value)) {
                  // Handle invalid NIF here
                }
                setState(() {});
              },
            ),
          ),
          Text(
            '${widget.controller.text.length}/$maxLength',
            style: const TextStyle(color: Color.fromARGB(255, 158, 158, 158)),
          ),
        ],
      ),
    );
  }
}

class MeuTextFieldcomEnter extends StatelessWidget {
  final controller;
  final String pedido;
  final bool Textesconde;

  const MeuTextFieldcomEnter({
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
        width: 600,
        child: TextField(
          controller: controller,
          obscureText: Textesconde,
          keyboardType: TextInputType.multiline,
          maxLines: null,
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

class MeuBox extends StatelessWidget {
  final String text;
  final String sectionName;
  final void Function()? onPressed;
  const MeuBox({super.key, required this.text, required this.sectionName, required this.onPressed,});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(8),
      ),
      padding: EdgeInsets.only(
        left: 15,
        bottom: 15,
      ),
      margin: const EdgeInsets.only(left: 20, right: 20, top: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              //Section Name
              Text(
                sectionName,
                style: TextStyle(color: Colors.grey[500]),
              ),

              //Butao de editar
              IconButton(
                  onPressed: () {},
                  icon: Icon(
                    Icons.settings,
                    color: Colors.grey[400],
                  ))
            ],
          ),

          //Text
          Text(text)
        ],
      ),
    );
  }
}
