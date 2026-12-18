import 'dart:io';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image/image.dart' as img;
import 'package:image_cropper/image_cropper.dart';
import 'package:libphonenumber/libphonenumber.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:dr_amigo/components/meu_textfield.dart';
import 'package:dr_amigo/components/meubutao.dart';
import 'package:dr_amigo/functions/security_utils.dart';

class DefiM extends StatefulWidget {
  final String email;

  const DefiM({required this.email});

  @override
  _DefiMState createState() => _DefiMState();
}

class _DefiMState extends State<DefiM> {
  final emailController = TextEditingController();
  final nomeProfController = TextEditingController();
  final numeroTelemovelController = TextEditingController();
  final localidadeController = TextEditingController();
  File? _profileImage;
  Uint8List? _webImageBytes;
  String? _profileImageUrl;
  String selectedCountryCode = '+351';
  List<Map<String, dynamic>> documentosProf = [];
  Map<String, dynamic>? cartaoOrdem;

  @override
  void initState() {
    super.initState();
    _loadMedicoData();
  }

Future<void> _loadMedicoData() async {
  try {
    DocumentSnapshot doc = await FirebaseFirestore.instance.collection('Medico').doc(widget.email).get();
    if (doc.exists) {
      setState(() {
        emailController.text = doc['Email'] ?? '';
        nomeProfController.text = doc['NomeProfissional'] ?? '';
        String numeroCompleto = doc['NumeroTelemovel'] ?? '';
        
        if (numeroCompleto.length > 9) {
          int phoneLength = 9;
          String phoneNumber = numeroCompleto.substring(numeroCompleto.length - phoneLength);
          String countryCode = numeroCompleto.substring(0, numeroCompleto.length - phoneLength);
          
          selectedCountryCode = countryCode;
          numeroTelemovelController.text = phoneNumber;
        } else {
          numeroTelemovelController.text = numeroCompleto;
        }
        localidadeController.text = doc['Localidade'] ?? '';
        _profileImageUrl = doc['Pfp'];
        if (doc['DocumentosProf'] != null) {
          for (String url in List<String>.from(doc['DocumentosProf'])) {
            String fileName = url.split('%2F').last.split('?').first;
            documentosProf.add({'name': formatDocumentName(fileName), 'url': url});
          }
        }
        if (doc['CartaoOrdem'] != null) {
          String cartaoName = doc['CartaoOrdem'].split('%2F').last.split('?').first;
          cartaoOrdem = {'name': formatDocumentName(cartaoName), 'url': doc['CartaoOrdem']};
        }
      });
    }
  } catch (e) {
    print('Erro ao carregar dados do Profissional de Saúde: $e');
  }
}
String formatDocumentName(String originalName) {
  return SecurityUtils.sanitizeFileName(originalName);
}

  Future<void> _selectFile({required bool isDocumentoProf}) async {
    final result = await FilePicker.platform.pickFiles(
      allowMultiple: isDocumentoProf,
      withData: true,
      type: FileType.custom,
      allowedExtensions: ['pdf', 'png', 'jpg', 'jpeg', 'webp'],
    );

    if (result != null && result.files.isNotEmpty) {
      for (final file in result.files) {
        if (file.bytes == null ||
            !SecurityUtils.isWithinSizeLimit(file.bytes!.length, maxMegabytes: 10)) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              customSnackBar('Cada documento deve ter no máximo 10 MB.'),
            );
          }
          return;
        }
      }
      final action = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Adicionar ou substituir documentos?'),
          content: const Text('Deseja adicionar novos documentos ou substituir os documentos atuais pelos novos?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, 'add'),
              child: const Text('Adicionar'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, 'replace'),
              child: const Text('Substituir'),
            ),
          ],
        ),
      );

      if (action == 'replace') {
        if (isDocumentoProf) {
          setState(() {
            documentosProf = result.files.map((file) => {
              'name': formatDocumentName(file.name),
              'bytes': file.bytes!,
            }).toList();
          });
        } else {
          setState(() {
            cartaoOrdem = {
              'name': formatDocumentName(result.files.single.name),
              'bytes': result.files.single.bytes!,
            };
          });
        }
      } else if (action == 'add') {
        if (isDocumentoProf) {
          setState(() {
            documentosProf.addAll(result.files.map((file) => {
              'name': formatDocumentName(file.name),
              'bytes': file.bytes!,
            }).toList());
          });
        } else {
          setState(() {
            cartaoOrdem = {
              'name': formatDocumentName(result.files.single.name),
              'bytes': result.files.single.bytes!,
            };
          });
        }
      }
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
        final bytes = await pickedFile.readAsBytes();
        final image = img.decodeImage(Uint8List.fromList(bytes));
        if (image != null) {
          final resized = img.copyResize(image, width: 400, height: 400);
          setState(() {
            _webImageBytes = Uint8List.fromList(img.encodePng(resized));
            _profileImage = null;
          });
        }
      } else {
        final croppedFile = await ImageCropper().cropImage(
          sourcePath: pickedFile.path,
          aspectRatioPresets: [
            CropAspectRatioPreset.square,
          ],
          uiSettings: [
            AndroidUiSettings(
              toolbarTitle: 'Recortar Imagem',
              toolbarColor: Colors.blue,
              toolbarWidgetColor: Colors.white,
              initAspectRatio: CropAspectRatioPreset.square,
              lockAspectRatio: true,
            ),
            IOSUiSettings(
              title: 'Recortar Imagem',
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
      print('Erro ao processar imagem: $e');
    }
  }

  Future<void> _saveMedico() async {
    try {
      if (_profileImage == null && (_webImageBytes == null && (_profileImageUrl == null || _profileImageUrl!.isEmpty))) {
        ScaffoldMessenger.of(context).showSnackBar(
          customSnackBar('Por favor, selecione uma imagem de perfil'),
        );
        return;
      }

      final String ownerEmail =
          FirebaseAuth.instance.currentUser?.email ?? widget.email;
      List<String> documentosUrls = [];
      if (documentosProf.isNotEmpty) {
        for (var doc in documentosProf) {
          if (doc.containsKey('bytes')) {
            final String safeName = SecurityUtils.sanitizeFileName(doc['name']);
            final docRef = FirebaseStorage.instance
                .ref()
                .child('documentos_prof/$ownerEmail/$safeName');
            await docRef.putData(
              doc['bytes'],
              SettableMetadata(
                contentType: SecurityUtils.inferContentType(
                  safeName,
                  defaultType: 'application/pdf',
                ),
              ),
            );
            documentosUrls.add(await docRef.getDownloadURL());
          } else {
            documentosUrls.add(doc['url']);
          }
        }
      }

      String cartaoUrl = '';
      if (cartaoOrdem != null) {
        if (cartaoOrdem!.containsKey('bytes')) {
          final String safeCartao =
              SecurityUtils.sanitizeFileName(cartaoOrdem!['name']);
          final cartaoRef = FirebaseStorage.instance
              .ref()
              .child('cartao_ordem/$ownerEmail/$safeCartao');
          await cartaoRef.putData(
            cartaoOrdem!['bytes'],
            SettableMetadata(
              contentType: SecurityUtils.inferContentType(
                safeCartao,
                defaultType: 'application/pdf',
              ),
            ),
          );
          cartaoUrl = await cartaoRef.getDownloadURL();
        } else {
          cartaoUrl = cartaoOrdem!['url'];
        }
      }

      String? profileImageUrl;
      if (_profileImage != null || _webImageBytes != null) {
        final storageRef = FirebaseStorage.instance.ref().child(
            'profile_images/$ownerEmail/${DateTime.now().millisecondsSinceEpoch}.png');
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
        profileImageUrl = await snapshot.ref.getDownloadURL();
      }

      await FirebaseFirestore.instance.collection('Medico').doc(ownerEmail).update({
        'NomeProfissional': nomeProfController.text.trim(),
        'NumeroTelemovel': '$selectedCountryCode${numeroTelemovelController.text.trim()}',
        'Localidade': localidadeController.text.trim(),
        'DocumentosProf': documentosUrls,
        'CartaoOrdem': cartaoUrl.isNotEmpty ? cartaoUrl : FieldValue.delete(),
        'Pfp': profileImageUrl ?? _profileImageUrl,
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        customSnackBar('Informações atualizadas com sucesso!', color: Colors.green),
      );
    } catch (e) {
      debugPrint('Erro ao atualizar médico: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        customSnackBar('Não foi possível atualizar as informações.'),
      );
    }
  }

  Future<void> _signOut() async {
    await FirebaseAuth.instance.signOut();
    Navigator.of(context).pushReplacementNamed('/login');
  }

  Future<void> _deactivateAccount() async {
    try {
      await FirebaseFirestore.instance.collection('Medico').doc(emailController.text.trim()).update({
        'IsActive': '0',
      });

      ScaffoldMessenger.of(context).showSnackBar(
        customSnackBar('Conta desativada com sucesso!', color: Colors.green),
      );

      Navigator.of(context).pushReplacementNamed('/login');
    } catch (e) {
      debugPrint('Erro ao desativar conta: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        customSnackBar('Não foi possível desativar a conta.'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: FutureBuilder(
        future: FirebaseFirestore.instance.collection('Medico').doc(widget.email).get(),
        builder: (BuildContext context, AsyncSnapshot snapshot) {
          if (!snapshot.hasData) {
            return Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation(Colors.blue),
              ),
            );
          }
          return ListView(
            physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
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
                            (_profileImageUrl == null || _profileImageUrl!.isEmpty)
                        ? Icon(Icons.add_a_photo, size: 70, color: Colors.blue)
                        : null,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Form(
                child: Column(
                  children: [
                    MeuTextField(
                      controller: nomeProfController,
                      pedido: "Nome Profissional",
                      Textesconde: false,
                      focusNode: FocusNode(),
                    ),
                    const SizedBox(height: 10),
                    MeuTextFieldTelemovel(
                      controller: numeroTelemovelController,
                      focusNode: FocusNode(),
                      onCountryCodeChanged: (code) {
                        setState(() {
                          String numeroCompleto = numeroTelemovelController.text;
                          selectedCountryCode = code.dialCode!;
                          if (numeroCompleto.startsWith(selectedCountryCode)) {
                            numeroTelemovelController.text = numeroCompleto.substring(selectedCountryCode.length);
                          }
                        });
                      },
                      selectedCountryCode: selectedCountryCode,
                    ),
                    const SizedBox(height: 10),
                    MeuTextField(
                      controller: localidadeController,
                      pedido: "Localidade",
                      Textesconde: false,
                      focusNode: FocusNode(),
                    ),
                    const SizedBox(height: 20),
                    if (kIsWeb)
                      Column(
                        children: [
                          SizedBox(
                            width: MediaQuery.of(context).size.width > 600
                                ? 600
                                : MediaQuery.of(context).size.width - 50,
                            height: 60,
                            child: ElevatedButton(
                              onPressed: () => _selectFile(isDocumentoProf: true),
                              child: Text('Selecionar Documentos de Profissão (PDF/Imagem)'),
                              style: ElevatedButton.styleFrom(
                                minimumSize: Size(200, 50),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: documentosProf.map((doc) => Padding(
                              padding: const EdgeInsets.symmetric(vertical: 5.0),
                              child: ListTile(
                                title: Center(child: Text(doc['name'])),
                              ),
                            )).toList(),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: MediaQuery.of(context).size.width > 600
                                ? 600
                                : MediaQuery.of(context).size.width - 50,
                            height: 60,
                            child: ElevatedButton(
                              onPressed: () => _selectFile(isDocumentoProf: false),
                              child: Text('Selecionar Cartão da Ordem dos Médicos (PDF/Imagem)'),
                              style: ElevatedButton.styleFrom(
                                minimumSize: Size(200, 50),
                              ),
                            ),
                          ),
                          if (cartaoOrdem != null)
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 5.0),
                                  child: ListTile(
                                    title: Center(child: Text(cartaoOrdem!['name'])),
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: MediaQuery.of(context).size.width > 600
                          ? 600
                          : MediaQuery.of(context).size.width - 50,
                      height: 60,
                      child: ElevatedButton(
                        onPressed: _saveMedico,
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
                        onPressed: _deactivateAccount,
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
