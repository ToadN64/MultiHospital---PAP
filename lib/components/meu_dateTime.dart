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

  Future<void> _showDatePicker(BuildContext context) async {
    // Define limites seguros (evita crash se DateTime.now() > lastDate original)
    final now = DateTime.now();
    final firstDate = DateTime(1800);
    final lastDate = DateTime(
        now.year + 100); // bem no futuro para não rebentar nos próximos anos

    // Tenta usar uma data já existente no controller (yyyy-MM-dd)
    DateTime initialDate = now;
    if (widget.controler.text.isNotEmpty) {
      try {
        initialDate = DateFormat('yyyy-MM-dd').parse(widget.controler.text);
      } catch (_) {
        // ignora formato inválido
      }
    }
    // Garante que initialDate está dentro dos limites
    if (initialDate.isBefore(firstDate)) initialDate = firstDate;
    if (initialDate.isAfter(lastDate))
      initialDate = now.isBefore(lastDate) ? now : lastDate;

    try {
      final DateTime? picked = await showDatePicker(
        context: context,
        initialDate: initialDate,
        firstDate: firstDate,
        lastDate: lastDate,
        locale: const Locale('pt', 'PT'),
        builder: (BuildContext context, Widget? child) {
          return Theme(
            data: ThemeData(
              colorScheme: ThemeData().colorScheme.copyWith(
                    primary: Colors.blue,
                  ),
              dialogBackgroundColor: Colors.white,
            ),
            child: child ?? const SizedBox.shrink(),
          );
        },
      );
      if (!mounted) return; // evita setState após dispose
      if (picked != null) {
        final formattedDate = DateFormat('yyyy-MM-dd').format(picked);
        setState(() {
          _selectedBirthdate = formattedDate;
          widget.controler.text = _selectedBirthdate;
        });
      }
    } catch (e) {
      // Em caso de erro inesperado mostra SnackBar em vez de crash
      if (!mounted) return;
      debugPrint('Erro ao abrir o seletor de data: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível abrir o seletor de data.')),
      );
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
            hintText: 'Data de Nascimento',
          ),
        ),
      ),
    );
  }
}
