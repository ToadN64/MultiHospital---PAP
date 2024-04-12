import 'package:dr_amigo/components/meubutao.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../Conta.dart'; // Certifique-se de importar o arquivo Conta.dart

class Defi extends StatelessWidget {
  const Defi ({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context){
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'Texto aqui', // Adicione o texto que você deseja exibir aqui
            style: TextStyle(fontSize: 50),
          ),
          MeuBotao(
            textoBotao: 'Clique Aqui',
            corBotao: Colors.blue,
            iconeBotao: Icons.arrow_forward,
            tituloBotao: 'Próximo',
            onTap: () {
  // Navigator.push(
    
  //   context
  //   // MaterialPageRoute(builder: (context) => Conta()), 
  // );
},

          ),
        ],
      ),
    );
  }
}
