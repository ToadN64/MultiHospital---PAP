import 'package:dr_amigo/components/meubutao.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../Conta.dart'; // Certifique-se de importar o arquivo Conta.dart

class Defi extends StatefulWidget {
  final String currentUserId;
  final String visitedUserId;
  const Defi(
      {Key? key, required this.currentUserId, required this.visitedUserId})
      : super(key: key);

  @override
  _DefiState createState() => _DefiState();
}

class _DefiState extends State<Defi> {
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Texto aqui', // Adicione o texto que você deseja exibir aqui
              style: TextStyle(fontSize: 50),
            ),
            MeuBotao(
              //Todo: Parte 3 - https://youtu.be/9tnfmCOPEhY?si=YH6-hfwdjg0HoJJF&t=316
              textoBotao: 'Clique Aqui',
              corBotao: Colors.blue,
              iconeBotao: Icons.arrow_forward,
              tituloBotao: 'Próximo',
              onTap: () {
                // Navigator.push(
                //   context,
                //   MaterialPageRoute(builder: (context) => Conta()),
                // );
              },
            ),
          ],
        ),
      ),
    );
  }
}
