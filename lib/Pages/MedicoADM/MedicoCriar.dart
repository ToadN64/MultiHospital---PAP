import 'dart:io';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dr_amigo/components/meu_dateTime.dart';
import 'package:dr_amigo/components/meu_textfield.dart';
import 'package:dr_amigo/functions/nif_validator.dart';
import 'package:dr_amigo/functions/security_utils.dart';
import 'package:dr_amigo/functions/validator.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image/image.dart' as img;
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

class MedicoCriar extends StatefulWidget {
  @override
  _MedicoCriarState createState() => _MedicoCriarState();
}

class _MedicoCriarState extends State<MedicoCriar> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final emailPessoalController = TextEditingController();
  final nomeProfController = TextEditingController();
  final numeroTelemovelController = TextEditingController();
  final nifController = TextEditingController();
  final dataNascController = TextEditingController();
  final localidadeController = TextEditingController();
  final List<String> selectedCargos = [];
  List<Map<String, dynamic>> documentosProf = [];
  List<String> documentosUrls = [];
  Map<String, dynamic>? cartaoOrdem;
  String selectedCountryCode = '+351';
  Uint8List? _webImageBytes;
  File? _profileImage;
  String? _profileImageUrl;

  List<String> especialidades = [];

  @override
  void initState() {
    super.initState();
    _loadEspecialidades();
  }

  Future<void> _loadEspecialidades() async {
    final snapshot = await FirebaseFirestore.instance.collection('Cargo').get();
    final especialidadesData = snapshot.docs.where((doc) {
      final data = doc.data() as Map<String, dynamic>;
      return data['IsActive'] == 1;
    }).map((doc) => doc.id).toList();
    setState(() {
      especialidades = especialidadesData;
    });
  }
String formatDocumentName(String originalName) {
  return SecurityUtils.sanitizeFileName(originalName);
}

  Future<void> _selectFile({required bool isDocumentoProf}) async {
    try {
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
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              customSnackBar('Cada documento deve ter no máximo 10 MB.'),
            );
            return;
          }
        }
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
      }
    } catch (e) {
      debugPrint('Error selecting file: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        customSnackBar('Não foi possível selecionar o ficheiro.'),
      );
    }
  }

  Future<void> _selectCartaoOrdemFile() async {
    final selectedOption = await showDialog<FileType>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Selecione o tipo de arquivo'),
          content: Text('Escolha se o cartão da ordem é uma imagem ou PDF.'),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(context, FileType.image),
              child: Text('Imagem'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, FileType.custom),
              child: Text('PDF'),
            ),
          ],
        );
      },
    );

    if (selectedOption != null) {
      final result = await FilePicker.platform.pickFiles(
        withData: true,
        type: selectedOption == FileType.image ? FileType.custom : selectedOption,
        allowedExtensions: selectedOption == FileType.custom ? ['pdf'] : ['png', 'jpg', 'jpeg', 'webp'],
      );

      if (result != null && result.files.isNotEmpty) {
        final single = result.files.single;
        if (single.bytes == null ||
            !SecurityUtils.isWithinSizeLimit(single.bytes!.length, maxMegabytes: 10)) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            customSnackBar('O ficheiro deve ter no máximo 10 MB.'),
          );
          return;
        }
        setState(() {
          cartaoOrdem = {
            'name': formatDocumentName(single.name),
            'bytes': single.bytes!,
          };
        });
      }
    }
  }

  Future<void> _processImage(XFile pickedFile) async {
    try {
      if (kIsWeb) {
        final bytes = await pickedFile.readAsBytes();
        final image = img.decodeImage(Uint8List.fromList(bytes));
        if (image != null) {
          final cropped = img.copyCrop(image, 0, 0, 400, 400);
          setState(() {
            _webImageBytes = Uint8List.fromList(img.encodePng(cropped));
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
      debugPrint('Error processing image: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        customSnackBar('Não foi possível processar a imagem.'),
      );
    }
  }


  bool isValidAge(String birthdate) {
    try {
      final date = DateFormat('yyyy-MM-dd').parseStrict(birthdate);
      final now = DateTime.now();
      final age = now.year - date.year;
      if (now.month < date.month || (now.month == date.month && now.day < date.day)) {
        return age - 1 >= 18;
      }
      return age >= 18;
    } catch (e) {
      return false;
    }
  }
  Future<void> _saveMedico() async {
    final String email = emailController.text.trim().toLowerCase();
    final String password = passwordController.text.trim();
    final String emailPessoal = emailPessoalController.text.trim().toLowerCase();
    final String nif = nifController.text.trim();

    if (email.isEmpty ||
        password.isEmpty ||
        emailPessoal.isEmpty ||
        nomeProfController.text.trim().isEmpty ||
        numeroTelemovelController.text.trim().isEmpty ||
        nif.isEmpty ||
        dataNascController.text.trim().isEmpty ||
        localidadeController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        customSnackBar('Por favor, preencha todos os campos'),
      );
      return;
    }

    if (!validatorBloc.isValidEmail(email) || !validatorBloc.isValidEmail(emailPessoal)) {
      ScaffoldMessenger.of(context).showSnackBar(
        customSnackBar('Por favor, insira endereços de email válidos'),
      );
      return;
    }

    final String? passErr = SecurityUtils.validateStrongPassword(password);
    if (passErr != null) {
      ScaffoldMessenger.of(context).showSnackBar(customSnackBar(passErr));
      return;
    }

    if (!isValidNIF(nif)) {
      ScaffoldMessenger.of(context).showSnackBar(
        customSnackBar('NIF inválido'),
      );
      return;
    }

    if (!isValidAge(dataNascController.text.trim())) {
      ScaffoldMessenger.of(context).showSnackBar(
        customSnackBar('Idade deve ser maior que 18 anos'),
      );
      return;
    }

    if (_profileImage == null && _webImageBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        customSnackBar('Por favor, selecione uma imagem de perfil'),
      );
      return;
    }
    if (documentosProf.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        customSnackBar('Por favor, selecione os documentos de profissão'),
      );
      return;
    }
    if (cartaoOrdem == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        customSnackBar('Por favor, selecione o cartão da ordem dos médicos'),
      );
      return;
    }
    if (selectedCargos.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        customSnackBar('Por favor, selecione pelo menos uma especialidade'),
      );
      return;
    }

    try {
      final bool nifExists = await SecurityUtils.isNifRegistered(nif);
      if (nifExists) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          customSnackBar('NIF já está registado'),
        );
        return;
      }

      await SecurityUtils.createAuthUserPreservingSession(
        email: email,
        password: password,
      );

      documentosUrls = [];
      for (var doc in documentosProf) {
        final String safeName = SecurityUtils.sanitizeFileName(doc['name']);
        final docRef = FirebaseStorage.instance
            .ref()
            .child('documentos_prof/$email/$safeName');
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
      }

      String cartaoUrl = '';
      if (cartaoOrdem != null) {
        final String safeCartaoName =
            SecurityUtils.sanitizeFileName(cartaoOrdem!['name']);
        final cartaoRef = FirebaseStorage.instance
            .ref()
            .child('cartao_ordem/$email/$safeCartaoName');
        await cartaoRef.putData(
          cartaoOrdem!['bytes'],
          SettableMetadata(
            contentType: SecurityUtils.inferContentType(
              safeCartaoName,
              defaultType: 'application/pdf',
            ),
          ),
        );
        cartaoUrl = await cartaoRef.getDownloadURL();
      }

      String? profileImageUrl;
      if (_profileImage != null || _webImageBytes != null) {
        final storageRef = FirebaseStorage.instance.ref().child(
            'profile_images/$email/${DateTime.now().millisecondsSinceEpoch}.png');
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
          final int fileLen = await _profileImage!.length();
          if (!SecurityUtils.isWithinSizeLimit(fileLen, maxMegabytes: 5)) {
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

      await FirebaseFirestore.instance.collection('Medico').doc(email).set({
        'Email': email,
        'EmailPessoal': emailPessoal,
        'NomeProfissional': nomeProfController.text.trim(),
        'NumeroTelemovel': '$selectedCountryCode${numeroTelemovelController.text.trim()}',
        'Nif': nif,
        'DataNascimento': DateTime.parse(dataNascController.text.trim()),
        'Localidade': localidadeController.text.trim(),
        'Cargos': selectedCargos,
        'DocumentosProf': documentosUrls,
        'CartaoOrdem': cartaoUrl,
        'Pfp': profileImageUrl,
        'pacientesassociados': [],
        'IsActive': "1",
      });
      await SecurityUtils.registerNif(nif: nif, ownerEmail: email);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        customSnackBar('Profissional de Saúde criado com sucesso!', color: Colors.green),
      );

      Navigator.pop(context);
    } catch (e) {
      debugPrint('Erro ao criar médico: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        customSnackBar('Não foi possível criar o Profissional de Saúde.'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Criar Profissinal de Saúde'),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            GestureDetector(
              onTap: () async {
                final pickedFile = await ImagePicker().pickImage(source: ImageSource.gallery);
                if (pickedFile != null) {
                  _processImage(pickedFile);
                }
              },
              child: CircleAvatar(
                radius: 50,
                backgroundColor: Colors.grey[300],
                backgroundImage: _getImageProvider(),
                child: _profileImage == null && _webImageBytes == null && _profileImageUrl == null
                    ? Icon(Icons.camera_alt, size: 50, color: Colors.grey[800])
                    : null,
              ),
            ),
            SizedBox(height: 16),
            MeuTextEmail(
              controller: emailController,
              pedido: 'Email',
              Textesconde: false,
              focusNode: FocusNode(),
            ),
            SizedBox(height: 10),
            MeuTextField(
              controller: passwordController,
              pedido: 'Senha',
              Textesconde: true,
              focusNode: FocusNode(),
            ),
            SizedBox(height: 10),
            MeuTextEmail(
              controller: emailPessoalController,
              pedido: 'Email Pessoal',
              Textesconde: false,
              focusNode: FocusNode(),
            ),
            SizedBox(height: 10),
            MeuTextField(
              controller: nomeProfController,
              pedido: 'Nome Profissional',
              Textesconde: false,
              focusNode: FocusNode(),
            ),
            SizedBox(height: 10),
            MeuTextFieldTelemovel(
              controller: numeroTelemovelController,
              focusNode: FocusNode(),
              onCountryCodeChanged: (code) {
                setState(() {
                  selectedCountryCode = code.dialCode!;
                });
              },
              selectedCountryCode: selectedCountryCode,
            ),
            SizedBox(height: 10),
            MeuTextFieldNumerico(
              controller: nifController,
              focusNode: FocusNode(),
            ),
            SizedBox(height: 10),
            Meu_DateTimePick(
              pedido: 'Data de Nascimento',
              controler: dataNascController,
            ),
            SizedBox(height: 10),
            MeuTextField(
              controller: localidadeController,
              pedido: 'Localidade',
              Textesconde: false,
              focusNode: FocusNode(),
            ),
            SizedBox(height: 10),
            Align(
              alignment: Alignment.center,
              child: SizedBox(
                width: 300,
                child: DropdownButtonFormField<String>(
                  decoration: InputDecoration(
                    labelText: 'Especialidade',
                    border: OutlineInputBorder(),
                  ),
                  items: especialidades.map((especialidade) {
                    return DropdownMenuItem<String>(
                      value: especialidade,
                      child: Text(especialidade),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null && !selectedCargos.contains(value)) {
                      setState(() {
                        selectedCargos.add(value);
                      });
                    }
                  },
                ),
              ),
            ),
            SizedBox(height: 10),
            ElevatedButton(
              onPressed: () => _selectFile(isDocumentoProf: true),
              child: Text('Selecionar Documentos de Profissão (PDF)'),
            ),
            ...documentosProf.map((doc) => Text('Documento selecionado: ${doc['name']}')).toList(),
            SizedBox(height: 10),
            ElevatedButton(
              onPressed: _selectCartaoOrdemFile,
              child: Text('Selecionar Cartão da Ordem dos Médicos (PDF/Imagem)'),
            ),
            cartaoOrdem != null
                ? Text('Cartão selecionado: ${cartaoOrdem!['name']}')
                : SizedBox.shrink(),
            SizedBox(height: 20),
            ElevatedButton(
              onPressed: _saveMedico,
              child: Text('Criar Profissinal de Saúde'),
            ),
          ],
        ),
      ),
    );
  }

  ImageProvider<Object>? _getImageProvider() {
    if (_profileImage != null) {
      return FileImage(_profileImage!);
    } else if (_webImageBytes != null) {
      return MemoryImage(_webImageBytes!);
    } else if (_profileImageUrl != null) {
      return NetworkImage(_profileImageUrl!);
    } else {
      return null;
    }
  }
}

SnackBar customSnackBar(String message, {Color color = Colors.red}) {
  return SnackBar(
    content: Container(
      padding: EdgeInsets.all(16),
      height: 90,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.all(Radius.circular(20)),
      ),
      child: Text(message, style: TextStyle(color: Colors.white)),
    ),
    behavior: SnackBarBehavior.floating,
    backgroundColor: Colors.transparent,
    elevation: 0.0,
  );
}

