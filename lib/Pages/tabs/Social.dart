import "package:cloud_firestore/cloud_firestore.dart";
import "package:dr_amigo/Constants/Constants.dart";
import "package:dr_amigo/Pages/screens/CriarPostScreen.dart";
import "package:dr_amigo/components/meu_textfield.dart";
import "package:dr_amigo/components/muro_posts.dart";
import "package:firebase_auth/firebase_auth.dart";
import "package:flutter/material.dart";
import "package:flutter/rendering.dart";

class SocialH extends StatefulWidget {
  const SocialH({Key? key}) : super(key: key);

  @override
  _SocialHState createState() => _SocialHState();
}

class _SocialHState extends State<SocialH> {
  //Utilizador
  final User = FirebaseAuth.instance.currentUser!;
  //texto
  final textControl = TextEditingController();
  //Sair da Conta
  void signOut() {
    FirebaseAuth.instance.signOut();
  }

  //Postar
  void Postar() {
    //só postar se tiver algo no texto
    if (textControl.text.isNotEmpty) {
      //Guardar na Base de Dados Firebase
      FirebaseFirestore.instance.collection("Posts").add({
        "Nome": User.email,
        "Message": textControl.text,
        "Tempo": Timestamp.now(),
        "Likes": [],
      });
    }
    //clear the textfield
    setState(() {
      textControl.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Muro"),
        actions: [
          IconButton(
            onPressed: signOut,
            icon: Icon(Icons.logout),
          ),
        ],
      ),
      body: Center(
        child: Column(
          children: [
            //Muro
            Expanded(
              child: StreamBuilder(
                stream: FirebaseFirestore.instance
                    .collection("Posts")
                    .orderBy(
                      "Tempo",
                      descending: false,
                    )
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.hasData) {
                    return ListView.builder(
                      itemCount: snapshot.data!.docs.length,
                      itemBuilder: (context, index) {
                        //Ter mensagem
                        final post = snapshot.data!.docs[index];
                        return MuroPost(
                          message: post['Message'],
                          usernome: post['Nome'],
                          PostId: post.id,
                          likes: List<String>.from(post['Likes'] ?? []),
                        );
                      },
                    );
                  } else if (snapshot.hasError) {
                    return Center(
                      child: Text("Erro: ${snapshot.error}"),
                    );
                  }
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                },
              ),
            ),

            //Publicar
            // Padding(
            //   padding: const EdgeInsets.all(8.0),
            //   child: Row(
            //     children: [
            //       Expanded(
            //         child: MeuTextFieldcomEnter(
            //           controller: textControl,
            //           pedido: "O que estás a pensar?",
            //           Textesconde: false,
            //         ),
            //       ),
            //       //Postar
            //       IconButton(
            //           onPressed: Postar,
            //           icon: const Icon(Icons.arrow_circle_up))
            //     ],
            //   ),
            // ),
            //logado como
            // Text(
            //   "Logado como:" + User.email!,
            //   style: TextStyle(color: Colors.grey),
            // ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: KtweeterColor,
        child: Icon(Icons.add),
        onPressed: () =>{
          Navigator.push(context, MaterialPageRoute(builder: (context)=>CriarPostScreen()))
        },
        ),
    );
  }
}
