import "package:dr_amigo/Pages/screens/CriarPostScreen.dart";
import "package:flutter/material.dart";

class SocialH extends StatelessWidget {
  const SocialH({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.white,
        child: Image.asset("assets/images/ami.png"),
        //Alterar isto para melhor
        onPressed: () {
          showDialog(
            context: context,
            barrierDismissible: false,  // Impede que o diálogo seja fechado ao tocar fora dele
            builder: (BuildContext context) {
              return AlertDialog(
                content: Container(
                  width: 300,
                  height: 400,
                  child: CriarPostScreen()),
                actions: <Widget>[
                  TextButton(
                    child: const Text('Fechar'),
                    onPressed: () {
                      Navigator.of(context).pop();
                    },
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

