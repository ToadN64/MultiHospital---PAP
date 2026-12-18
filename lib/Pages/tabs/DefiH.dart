import 'dart:io';
import 'dart:typed_data';
import 'package:dr_amigo/Constants/Constants.dart';
import 'package:dr_amigo/Models/UserModelH.dart';
import 'package:dr_amigo/Pages/auth/DatabaseService.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:dr_amigo/components/meu_textfield.dart';
import 'package:dr_amigo/functions/security_utils.dart';
import 'package:image/image.dart' as img; // Pacote de manipulação de imagens
import 'package:image_cropper/image_cropper.dart'; // Pacote de recorte de imagens
import 'package:country_code_picker/country_code_picker.dart'; // Pacote de seletor de código do país

class DefiH extends StatefulWidget {
  final String currentUserEmail;
  final String visitedHospitalEmail;

  const DefiH({
    Key? key,
    required this.currentUserEmail,
    required this.visitedHospitalEmail,
  }) : super(key: key);

  @override
  _DefiHState createState() => _DefiHState();
}

class _DefiHState extends State<DefiH> {
  final _formKey = GlobalKey<FormState>();

  final nomeController = TextEditingController();
  final numeroTelemovelController = TextEditingController();
  final tipoEstabelecimentoController = TextEditingController();
  File? _profileImage;
  Uint8List? _webImageBytes;
  String? _profileImageUrl;
  String selectedCountryCode = '+351'; 

  final nomeFocusNode = FocusNode();
  final numeroTelemovelFocusNode = FocusNode();
  final tipoEstabelecimentoFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _loadHospitalData();
  }

_loadHospitalData() async {
  DocumentSnapshot doc = await FirebaseFirestore.instance
      .collection('Hospital')
      .doc(widget.visitedHospitalEmail)
      .get();
  if (doc.exists) {
    HospitalModel hospitalModel = HospitalModel.fromDoc(doc);
    setState(() {
      nomeController.text = hospitalModel.nome;
      RegExp regExp = RegExp(r'(\+\d+)(\d{9})$');
      Match? match = regExp.firstMatch(hospitalModel.numeroTelemovel);
      if (match != null && match.groupCount == 2) {
        selectedCountryCode = match.group(1)!; // Extracted country code
        numeroTelemovelController.text = match.group(2)!; // Last 9 digits
      } else {
        numeroTelemovelController.text = hospitalModel.numeroTelemovel;
      }
      tipoEstabelecimentoController.text = hospitalModel.tipoEstabelecimento;
      _profileImageUrl = hospitalModel.fotoPerfil;
    });
  } else {
    print('Documento não encontrado.');
  }
}
  Future<void> _selectProfileImage() async {
    try {
      final ImageSource? source = await showDialog<ImageSource>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Selecione a fonte da imagem'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, ImageSource.camera),
              child: const Text('Câmera'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, ImageSource.gallery),
              child: const Text('Galeria'),
            ),
          ],
        ),
      );

      if (source != null) {
        final XFile? pickedFile = await ImagePicker().pickImage(source: source);
        if (pickedFile != null) {
          _processImage(pickedFile);
        }
      }
    } catch (e) {
      print('Error selecting profile image: $e');
    }
  }

  Future<void> _processImage(XFile pickedFile) async {
    try {
      if (kIsWeb) {
        // Web: Processa a imagem diretamente
        final bytes = await pickedFile.readAsBytes();
        final image = img.decodeImage(Uint8List.fromList(bytes));
        if (image != null) {
          final cropped = img.copyCrop(image, 0, 0, 400, 400); // Exemplo de recorte
          setState(() {
            _webImageBytes = Uint8List.fromList(img.encodePng(cropped));
            _profileImage = null;
          });
        }
      } else {
        // Mobile: Usa ImageCropper
        final croppedFile = await ImageCropper().cropImage(
          sourcePath: pickedFile.path,
          aspectRatioPresets: [
            CropAspectRatioPreset.square,
          ],
          uiSettings: [
            AndroidUiSettings(
              toolbarTitle: 'Crop Image',
              toolbarColor: Colors.blue,
              toolbarWidgetColor: Colors.white,
              initAspectRatio: CropAspectRatioPreset.square,
              lockAspectRatio: true,
            ),
            IOSUiSettings(
              title: 'Crop Image',
            ),
          ],
        );

        if (croppedFile != null) {
          setState(() {
            _profileImage = File(croppedFile.path);
            _webImageBytes = null;
          });
        }
      }
    } catch (e) {
      print('Error processing image: $e');
    }
  }

  Future<void> _uploadProfileImage() async {
    if (_profileImage == null && _webImageBytes == null) return;
    final String? authEmail = FirebaseAuth.instance.currentUser?.email;
    if (authEmail == null || authEmail != widget.visitedHospitalEmail) return;

    try {
      final storageRef = FirebaseStorage.instance.ref().child(
          'profile_images/$authEmail/${DateTime.now().millisecondsSinceEpoch}.png');
      UploadTask uploadTask;
      if (kIsWeb && _webImageBytes != null) {
        if (!SecurityUtils.isWithinSizeLimit(_webImageBytes!.length, maxMegabytes: 5)) {
          throw Exception('Imagem excede 5 MB.');
        }
        uploadTask = storageRef.putData(
          _webImageBytes!,
          SettableMetadata(contentType: 'image/png'),
        );
      } else if (_profileImage != null) {
        final int len = await _profileImage!.length();
        if (!SecurityUtils.isWithinSizeLimit(len, maxMegabytes: 5)) {
          throw Exception('Imagem excede 5 MB.');
        }
        uploadTask = storageRef.putFile(
          _profileImage!,
          SettableMetadata(
            contentType: SecurityUtils.inferContentType(
              _profileImage!.path,
              defaultType: 'image/jpeg',
            ),
          ),
        );
      } else {
        return;
      }

      final snapshot = await uploadTask.whenComplete(() {});
      final downloadUrl = await snapshot.ref.getDownloadURL();

      await FirebaseFirestore.instance
          .collection('Hospital')
          .doc(authEmail)
          .update({'Foto Perfil': downloadUrl});
      setState(() {
        _profileImageUrl = downloadUrl;
      });
    } catch (e) {
      debugPrint('Erro ao fazer upload da imagem: $e');
    }
  }

  Future<void> _saveChanges() async {
    try{
    if (_profileImage != null || _webImageBytes != null) {
      await _uploadProfileImage();
    }
    await FirebaseFirestore.instance
        .collection('Hospital')
        .doc(widget.visitedHospitalEmail)
        .update({
      'Nome': nomeController.text,
      'Numero Telemovel': selectedCountryCode + numeroTelemovelController.text,
    });
      ScaffoldMessenger.of(context).showSnackBar(
        customSnackBar('Informações atualizadas com sucesso!', color: Colors.green),
      );
    } catch (e) {
      print('Erro ao salvar as alterações: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        customSnackBar('Erro ao salvar as alterações. Por favor, tente novamente.'),
      );
    }
  }

  void _signOut() async {
    await FirebaseAuth.instance.signOut();
    Navigator.of(context).pushReplacementNamed('/login');
  }

  void _deleteAccount() async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      await user.delete();
      Navigator.of(context).pushReplacementNamed('/signup');
    }
  }

  @override
  void dispose() {
    nomeController.dispose();
    numeroTelemovelController.dispose();
    tipoEstabelecimentoController.dispose();
    nomeFocusNode.dispose();
    numeroTelemovelFocusNode.dispose();
    tipoEstabelecimentoFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: FutureBuilder(
        future: FirebaseFirestore.instance
            .collection('Hospital')
            .doc(widget.visitedHospitalEmail)
            .get(),
        builder: (BuildContext context, AsyncSnapshot snapshot) {
          if (!snapshot.hasData) {
            return Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation(KtweeterColor),
              ),
            );
          }
          HospitalModel hospitalModel = HospitalModel.fromDoc(snapshot.data);
          return ListView(
            physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics()),
            padding: const EdgeInsets.all(16.0),
            children: [
              GestureDetector(
                onTap: _selectProfileImage,
                child: Center(
                  child: CircleAvatar(
                    radius: 70,
                    backgroundColor: Colors.white,
                    backgroundImage: _getImageProvider(),
                    child: _profileImage == null &&
                            _webImageBytes == null &&
                            (_profileImageUrl == null ||
                                _profileImageUrl!.isEmpty)
                        ? Icon(Icons.add_a_photo,
                            size: 150, color: Colors.blue)
                        : null,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Form(
                key: _formKey,
                child: Column(
                  children: [
                    MeuTextField(
                      controller: nomeController,
                      pedido: "Nome",
                      Textesconde: false,
                      focusNode: nomeFocusNode,
                    ),
                    const SizedBox(height: 10),
                    MeuTextFieldTelemovel(
                      controller: numeroTelemovelController,
                      focusNode: numeroTelemovelFocusNode,
                      onCountryCodeChanged: (code) {
                        setState(() {
                          selectedCountryCode = code.dialCode!;
                        });
                      },
                      selectedCountryCode: selectedCountryCode,
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: MediaQuery.of(context).size.width > 600
                          ? 600
                          : MediaQuery.of(context).size.width - 50,
                      height: 60,
                      child: ElevatedButton(
                        onPressed: _saveChanges,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                        ),
                        child: const Text('Salvar Alterações'),
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: MediaQuery.of(context).size.width > 600
                          ? 600
                          : MediaQuery.of(context).size.width - 50,
                      height: 60,
                      child: ElevatedButton(
                        onPressed: _signOut,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.black,
                        ),
                        child: const Text('Sair da Sessão'),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: MediaQuery.of(context).size.width > 600
                          ? 600
                          : MediaQuery.of(context).size.width - 50,
                      height: 60,
                      child: ElevatedButton(
                        onPressed: _deleteAccount,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                        ),
                        child: const Text('Terminar Conta'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  ImageProvider<Object>? _getImageProvider() {
    try {
      if (_profileImage != null) {
        return FileImage(_profileImage!);
      } else if (_webImageBytes != null) {
        return MemoryImage(_webImageBytes!);
      } else if (_profileImageUrl != null && _profileImageUrl!.isNotEmpty) {
        return NetworkImage(_profileImageUrl!);
      } else {
        return null;
      }
    } catch (e) {
      print('Erro ao carregar a imagem: $e');
      return null;
    }
  }
    SnackBar customSnackBar(String content, {Color color = Colors.red}) {
    return SnackBar(
      content: Text(content),
      backgroundColor: color,
    );
  }
}