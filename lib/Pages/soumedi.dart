import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:country_code_picker/country_code_picker.dart';
import 'package:dr_amigo/components/meu_textfield.dart';
import 'package:dr_amigo/functions/nif_validator.dart';
import 'package:dr_amigo/functions/security_utils.dart';
import 'package:dr_amigo/functions/validator.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';

class SouMediPage extends StatefulWidget {
  final String currentUserEmail;

  const SouMediPage({Key? key, required this.currentUserEmail})
      : super(key: key);

  @override
  _SouMediPageState createState() => _SouMediPageState();
}

class _SouMediPageState extends State<SouMediPage> {
  final _formKey = GlobalKey<FormState>();
  final professionalEmailController = TextEditingController();
  final professionalPhoneController = TextEditingController();
  final fullNameController = TextEditingController();
  final nifController = TextEditingController();
  final localidadeController = TextEditingController();

  Uint8List? _profileImage;
  String _profileImageName = 'perfil.png';
  List<Map<String, dynamic>> _selectedDocuments = [];
  List<Map<String, dynamic>> _selectedOrdemDocuments = [];
  String selectedCountryCode = '+351';
  bool _isSubmitting = false;

  final professionalEmailFocusNode = FocusNode();
  final professionalPhoneFocusNode = FocusNode();
  final fullNameFocusNode = FocusNode();
  final nifFocusNode = FocusNode();
  final localidadeFocusNode = FocusNode();

  Future<void> _selectProfileImage() async {
    final FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      withData: true,
      allowedExtensions: ['png', 'jpg', 'jpeg', 'webp'],
    );

    if (result != null && result.files.single.bytes != null) {
      final PlatformFile file = result.files.single;
      if (!SecurityUtils.isWithinSizeLimit(file.bytes!.length, maxMegabytes: 5)) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('A imagem de perfil não pode exceder 5 MB.')),
          );
        }
        return;
      }
      setState(() {
        _profileImage = file.bytes!;
        _profileImageName = SecurityUtils.sanitizeFileName(
          file.name,
          fallback: 'perfil.png',
        );
      });
    }
  }

  Future<String?> _uploadBytes({
    required String storagePath,
    required Uint8List bytes,
    required String fileName,
    String defaultMime = 'application/pdf',
  }) async {
    final Reference ref = FirebaseStorage.instance.ref().child(storagePath);
    final SettableMetadata metadata = SettableMetadata(
      contentType:
          SecurityUtils.inferContentType(fileName, defaultType: defaultMime),
    );
    final TaskSnapshot snapshot = await ref.putData(bytes, metadata);
    return await snapshot.ref.getDownloadURL();
  }

  Future<void> _submitProfessionalDetails() async {
    if (_isSubmitting || !_validateForm()) return;

    setState(() => _isSubmitting = true);
    final String ownerEmail = widget.currentUserEmail.trim().toLowerCase();
    final int ts = DateTime.now().millisecondsSinceEpoch;

    try {
      String? profileImageUrl;
      if (_profileImage != null) {
        profileImageUrl = await _uploadBytes(
          storagePath: 'pedidos_medico/$ownerEmail/${ts}_$_profileImageName',
          bytes: _profileImage!,
          fileName: _profileImageName,
          defaultMime: 'image/png',
        );
      }

      final List<String> documentUrls = [];
      for (final doc in _selectedDocuments) {
        final String safeName = doc['name'] as String;
        final String? url = await _uploadBytes(
          storagePath: 'pedidos_medico/$ownerEmail/${ts}_doc_$safeName',
          bytes: doc['bytes'] as Uint8List,
          fileName: safeName,
        );
        if (url != null) documentUrls.add(url);
      }

      final List<String> ordemUrls = [];
      for (final doc in _selectedOrdemDocuments) {
        final String safeName = doc['name'] as String;
        final String? url = await _uploadBytes(
          storagePath: 'pedidos_medico/$ownerEmail/${ts}_ordem_$safeName',
          bytes: doc['bytes'] as Uint8List,
          fileName: safeName,
        );
        if (url != null) ordemUrls.add(url);
      }

      await FirebaseFirestore.instance
          .collection('PedidosVerificacaoMedico')
          .add({
        'submetidoPorEmail': ownerEmail,
        'nomeCompleto': fullNameController.text.trim(),
        'nif': nifController.text.trim(),
        'localidade': localidadeController.text.trim(),
        'emailProfissional': professionalEmailController.text.trim().toLowerCase(),
        'numeroTelemovel':
            '$selectedCountryCode${professionalPhoneController.text.trim()}',
        'fotoPerfilUrl': profileImageUrl ?? '',
        'documentosUrls': documentUrls,
        'cartaoOrdemUrls': ordemUrls,
        'estado': 'pendente',
        'timestamp': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Pedido de verificação submetido com segurança!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.of(context).maybePop();
      }
    } catch (e) {
      debugPrint('Erro ao submeter verificação de médico: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content:
                Text('Não foi possível submeter o pedido. Tente novamente.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  bool _validateForm() {
    final String profEmail = professionalEmailController.text.trim().toLowerCase();
    final String nif = nifController.text.trim();

    if (fullNameController.text.trim().isEmpty ||
        nif.isEmpty ||
        localidadeController.text.trim().isEmpty ||
        profEmail.isEmpty ||
        professionalPhoneController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Por favor, preencha todos os campos obrigatórios.')),
      );
      return false;
    }
    if (!isValidNIF(nif)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Por favor, insira um NIF válido.')),
      );
      return false;
    }
    if (!validatorBloc.isValidEmail(profEmail)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Por favor, insira um email profissional válido.')),
      );
      return false;
    }
    if (_selectedDocuments.isEmpty || _selectedOrdemDocuments.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text(
                'Anexe os documentos profissionais e o Cartão da Ordem.')),
      );
      return false;
    }
    return true;
  }

  Future<List<Map<String, dynamic>>?> _pickValidatedDocs() async {
    final FilePickerResult? result = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      withData: true,
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
    );

    if (result == null || result.files.isEmpty) return null;
    if (result.files.length > 5) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Selecione no máximo 5 ficheiros.')),
        );
      }
      return null;
    }

    final List<Map<String, dynamic>> items = [];
    for (final PlatformFile file in result.files) {
      if (file.bytes == null ||
          !SecurityUtils.isWithinSizeLimit(file.bytes!.length,
              maxMegabytes: 10)) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('Cada documento deve ter no máximo 10 MB.')),
          );
        }
        return null;
      }
      items.add({
        'name': SecurityUtils.sanitizeFileName(file.name),
        'bytes': file.bytes!,
      });
    }
    return items;
  }

  Future<void> _selectDocuments() async {
    final docs = await _pickValidatedDocs();
    if (docs != null) {
      setState(() => _selectedDocuments = docs);
    }
  }

  Future<void> _selectOrdemDocuments() async {
    final docs = await _pickValidatedDocs();
    if (docs != null) {
      setState(() => _selectedOrdemDocuments = docs);
    }
  }

  @override
  void dispose() {
    professionalEmailController.dispose();
    professionalPhoneController.dispose();
    fullNameController.dispose();
    nifController.dispose();
    localidadeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(height: 50),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8.0),
                    child: Text(
                      "Verificação de Médico",
                      style: TextStyle(
                        color: Colors.blue,
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Rubik',
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: _selectProfileImage,
                    child: CircleAvatar(
                      radius: 70,
                      backgroundColor: Colors.grey[300],
                      backgroundImage: _profileImage != null
                          ? MemoryImage(_profileImage!)
                          : null,
                      child: _profileImage == null
                          ? Icon(Icons.camera_alt,
                              size: 50, color: Colors.grey[800])
                          : null,
                    ),
                  ),
                  const SizedBox(height: 20),
                  MeuTextField(
                    controller: fullNameController,
                    pedido: "Nome Completo",
                    Textesconde: false,
                    focusNode: fullNameFocusNode,
                  ),
                  const SizedBox(height: 10),
                  MeuTextFieldNumerico(
                    controller: nifController,
                    focusNode: nifFocusNode,
                  ),
                  const SizedBox(height: 10),
                  MeuTextField(
                    controller: localidadeController,
                    pedido: "Localidade",
                    Textesconde: false,
                    focusNode: localidadeFocusNode,
                  ),
                  const SizedBox(height: 10),
                  MeuTextEmail(
                    controller: professionalEmailController,
                    pedido: "Email Profissional",
                    Textesconde: false,
                    focusNode: professionalEmailFocusNode,
                  ),
                  const SizedBox(height: 10),
                  MeuTextFieldTelemovel(
                    controller: professionalPhoneController,
                    focusNode: professionalPhoneFocusNode,
                    onCountryCodeChanged: (CountryCode code) {
                      setState(() {
                        selectedCountryCode = code.dialCode!;
                      });
                    },
                    selectedCountryCode: selectedCountryCode,
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: _selectDocuments,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      minimumSize: const Size(600, 50),
                    ),
                    child: const Text('Selecionar Documentos (PDF ou Imagem)'),
                  ),
                  if (_selectedDocuments.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: _selectedDocuments
                            .map((doc) => Text(doc['name'] as String))
                            .toList(),
                      ),
                    ),
                  const SizedBox(height: 10),
                  ElevatedButton(
                    onPressed: _selectOrdemDocuments,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      minimumSize: const Size(600, 50),
                    ),
                    child:
                        const Text('Selecionar Cartão de Ordem (PDF ou Imagem)'),
                  ),
                  if (_selectedOrdemDocuments.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: _selectedOrdemDocuments
                            .map((doc) => Text(doc['name'] as String))
                            .toList(),
                      ),
                    ),
                  const SizedBox(height: 30),
                  ElevatedButton(
                    onPressed: _isSubmitting ? null : _submitProfessionalDetails,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      minimumSize: const Size(600, 50),
                    ),
                    child: _isSubmitting
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text(
                            'Verificar',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 20,
                            ),
                          ),
                  ),
                  const SizedBox(height: 30),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
