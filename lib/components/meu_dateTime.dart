import 'package:flutter/material.dart';
import 'package:intl/intl.dart'; 

class Meu_DateTimePick extends StatefulWidget {
  final String pedido;
  final TextEditingController controler;

  const Meu_DateTimePick({
    super.key,
    required this.pedido,
    required this.controler,
  });

  @override
  _Meu_DateTimePickState createState() => _Meu_DateTimePickState();
}

class _Meu_DateTimePickState extends State<Meu_DateTimePick> {
  String _selectedBirthdate = 'Selecione a sua data de nascimento';

  void _showDatePicker(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(1800),
      lastDate: DateTime(2025),
      locale: const Locale('pt', 'PT'),
      builder: (BuildContext context, Widget? child) {
        return Theme(
          data: ThemeData(
            colorScheme: ThemeData().colorScheme.copyWith(
                  primary: Colors.blue,
                ),
            dialogBackgroundColor: Colors.white,
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      final formattedDate = DateFormat('yyyy-MM-dd').format(picked);
      setState(() {
        _selectedBirthdate = formattedDate;
        widget.controler.text = _selectedBirthdate;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 25.0),
      child: SizedBox(
        width: 600,
        child: TextField(
          readOnly: true,
          onTap: () => _showDatePicker(context),
          controller: widget.controler,
          decoration: const InputDecoration(
            enabledBorder: OutlineInputBorder(
                borderSide: BorderSide(color: Color.fromARGB(255, 8, 0, 255))),
            focusedBorder: OutlineInputBorder(
                borderSide: BorderSide(color: Color.fromARGB(255, 8, 0, 255))),
            fillColor: Colors.white,
            filled: true,
            hintText: "Data de Nascimento",
          ),
        ),
      ),
    );
  }
}