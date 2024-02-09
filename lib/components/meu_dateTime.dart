import 'package:flutter/material.dart';
import 'package:intl/intl.dart'; // Importe a biblioteca intl

class Meu_DateTimePick extends StatefulWidget {
  final String pedido;

  const Meu_DateTimePick({
    super.key,
    required this.pedido,
  });

  @override
  _Meu_DateTimePickState createState() => _Meu_DateTimePickState();
  String getSelectedDate() {
    return this.createState().getSelectedDate();
  }
}

class _Meu_DateTimePickState extends State<Meu_DateTimePick> {
  String _selectedDate = 'Selecione a sua data de nascimento';
  String getSelectedDate() {
    return _selectedDate;
  }

  void _showDatePicker(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(1800),
      lastDate: DateTime(2025),
      locale: const Locale('pt', 'PT'), // Adicione esta linha
      builder: (BuildContext context, Widget? child) {
        return Theme(
          data: ThemeData(
            colorScheme: ThemeData().colorScheme.copyWith(
                  primary: Colors.blue, // Altere para Colors.blue aqui
                ),
            dialogBackgroundColor:
                Colors.white, // Altere para Colors.white aqui
          ),
          child: child!,
        );
      },
    );
    if (picked != null &&
        DateFormat('dd/MM/yyyy').format(picked) != _selectedDate) {
      setState(() {
        _selectedDate = DateFormat('dd/MM/yyyy').format(picked);
      });
    }
    
  }

// void _showTimePicker(BuildContext context) async {
//     final TimeOfDay? picked = await showTimePicker(
//       context: context,
//       initialTime: TimeOfDay.now(),
//       builder: (BuildContext context, Widget? child) {
//         return Theme(
//           data: ThemeData(primarySwatch: Colors.blue), // Altere para Colors.blue aqui
//           child: child!,
//         );
//       },
//     );
//     if (picked != null && picked != TimeOfDay.now()) {
//       // Faça algo com o tempo escolhido
//     }
//   }

  Widget myWidget(Widget? child) {
    // Retorne um TimePickerDialog aqui
    return child!;
  }

@override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 25.0),
      child: SizedBox(
        width: 600, // Defina a largura máxima que você deseja aqui
        child: TextField(
          readOnly: true,
          onTap: () => _showDatePicker(context),
          controller: TextEditingController(
            text: _selectedDate, // Agora exibe o texto selecionado ou a data
          ),
          decoration: const InputDecoration(
            enabledBorder: OutlineInputBorder(
                borderSide: BorderSide(color: Color.fromARGB(255, 8, 0, 255))),
            focusedBorder: OutlineInputBorder(
                borderSide: BorderSide(color: Color.fromARGB(255, 8, 0, 255))),
            fillColor: Colors.white,
            filled: true,
            hintText: "Data de Nascimento",
          ),
          // style: TextStyle(
          //   color: Color.fromARGB(102, 102, 102, 102) // Altere para a cor que você deseja
          // ),
        ),
      ),
    );
  }
}
