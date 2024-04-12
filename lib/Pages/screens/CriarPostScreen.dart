import 'package:flutter/material.dart';

class CriarPostScreen extends StatefulWidget {
  const CriarPostScreen({Key? key}) : super(key: key);

  @override
  _CriarPostScreenState createState() => _CriarPostScreenState();
}

class _CriarPostScreenState extends State<CriarPostScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child:
        Text("Criar um Post"),
      ),
    );
  }
}
