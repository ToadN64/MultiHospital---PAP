import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dr_amigo/firebase_options.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class SecurityUtils {
  /// Reautentica o Administrador atual com a sua palavra-passe do Firebase Auth,
  /// substituindo PINs fixos hardcoded no código cliente.
  static Future<bool> confirmAdminPassword(
    BuildContext context, {
    String title = 'Confirmação de Administrador',
    String subtitle = 'Confirme a sua palavra-passe de administrador para continuar.',
  }) async {
    final User? user = FirebaseAuth.instance.currentUser;
    if (user == null || user.email == null) {
      return false;
    }

    final TextEditingController passwordController = TextEditingController();
    bool isSubmitting = false;
    String? errorText;

    final bool? confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return PopScope(
              canPop: false,
              child: AlertDialog(
                title: Text(title),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(subtitle),
                    const SizedBox(height: 12),
                    TextField(
                      controller: passwordController,
                      obscureText: true,
                      enabled: !isSubmitting,
                      decoration: InputDecoration(
                        hintText: 'Palavra-passe de administrador',
                        errorText: errorText,
                      ),
                    ),
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: isSubmitting
                        ? null
                        : () => Navigator.of(dialogContext).pop(false),
                    child: const Text('Cancelar'),
                  ),
                  ElevatedButton(
                    onPressed: isSubmitting
                        ? null
                        : () async {
                            final String pwd = passwordController.text.trim();
                            if (pwd.isEmpty) {
                              setDialogState(() {
                                errorText = 'Insira a sua palavra-passe.';
                              });
                              return;
                            }
                            setDialogState(() {
                              isSubmitting = true;
                              errorText = null;
                            });
                            try {
                              final AuthCredential credential =
                                  EmailAuthProvider.credential(
                                email: user.email!,
                                password: pwd,
                              );
                              await user.reauthenticateWithCredential(credential);
                              if (dialogContext.mounted) {
                                Navigator.of(dialogContext).pop(true);
                              }
                            } on FirebaseAuthException {
                              setDialogState(() {
                                isSubmitting = false;
                                errorText = 'Credenciais inválidas.';
                              });
                            } catch (_) {
                              setDialogState(() {
                                isSubmitting = false;
                                errorText = 'Não foi possível validar a sessão.';
                              });
                            }
                          },
                    child: isSubmitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Confirmar'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    passwordController.dispose();
    return confirmed == true;
  }

  /// Cria uma conta no Firebase Auth usando uma instância FirebaseApp secundária
  /// temporária, preservando a sessão autenticada do Administrador atual.
  static Future<void> createAuthUserPreservingSession({
    required String email,
    required String password,
  }) async {
    final String tempAppName =
        'AdminUserCreator_${DateTime.now().microsecondsSinceEpoch}';
    FirebaseApp? secondaryApp;
    try {
      secondaryApp = await Firebase.initializeApp(
        name: tempAppName,
        options: DefaultFirebaseOptions.currentPlatform,
      );
      final FirebaseAuth secondaryAuth =
          FirebaseAuth.instanceFor(app: secondaryApp);
      await secondaryAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      await secondaryAuth.signOut();
    } finally {
      await secondaryApp?.delete();
    }
  }

  /// Verifica se um NIF já está registado usando o índice seguro nif_registry
  /// (sem expor listagens das coleções Paciente, Medico ou Hospital).
  static Future<bool> isNifRegistered(String nif) async {
    final String cleanNif = nif.trim();
    if (!RegExp(r'^[0-9]{9}$').hasMatch(cleanNif)) {
      return false;
    }
    final DocumentSnapshot doc = await FirebaseFirestore.instance
        .collection('nif_registry')
        .doc(cleanNif)
        .get();
    return doc.exists;
  }

  /// Regista um NIF no índice nif_registry após criação autenticada da conta.
  static Future<void> registerNif({
    required String nif,
    required String ownerEmail,
  }) async {
    final String cleanNif = nif.trim();
    await FirebaseFirestore.instance
        .collection('nif_registry')
        .doc(cleanNif)
        .set({
      'ownerEmail': ownerEmail.trim().toLowerCase(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// Valida política de palavra-passe forte (mín. 8 caracteres, letras e números).
  static String? validateStrongPassword(String password) {
    if (password.isEmpty) {
      return 'Por favor, insira uma palavra-passe.';
    }
    if (password.length < 8) {
      return 'A palavra-passe deve ter pelo menos 8 caracteres.';
    }
    if (!RegExp(r'[A-Za-z]').hasMatch(password) ||
        !RegExp(r'[0-9]').hasMatch(password)) {
      return 'A palavra-passe deve incluir letras e números.';
    }
    return null;
  }

  /// Normaliza a verificação de IsActive (suportando 0 inteiro e "0" string).
  static bool isAccountInactive(Map<String, dynamic>? data) {
    if (data == null || !data.containsKey('IsActive')) return false;
    final dynamic value = data['IsActive'];
    return value == 0 || value == '0' || value == false;
  }

  /// Sanitiza nomes de ficheiros para prevenir Path Traversal (../) e caracteres inválidos.
  static String sanitizeFileName(String rawName, {String fallback = 'documento'}) {
    String decoded = rawName;
    try {
      decoded = Uri.decodeComponent(rawName);
    } catch (_) {
      decoded = rawName;
    }
    // Extrai apenas o último segmento caso contenha barras
    decoded = decoded.split(RegExp(r'[/\\]')).last;
    // Remove sequências de pontos consecutivos e caracteres fora da lista segura
    String cleaned = decoded
        .replaceAll(RegExp(r'\.+'), '.')
        .replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    cleaned = cleaned.replaceAll(RegExp(r'^[_.-]+'), '');
    if (cleaned.isEmpty) {
      return fallback;
    }
    if (cleaned.length > 80) {
      final int dotIndex = cleaned.lastIndexOf('.');
      if (dotIndex > 0 && cleaned.length - dotIndex <= 8) {
        final String ext = cleaned.substring(dotIndex);
        cleaned = '${cleaned.substring(0, 72)}$ext';
      } else {
        cleaned = cleaned.substring(0, 80);
      }
    }
    return cleaned;
  }

  /// Devolve o MIME type seguro com base na extensão permitida.
  static String inferContentType(String fileName, {String defaultType = 'application/octet-stream'}) {
    final String lower = fileName.toLowerCase();
    if (lower.endsWith('.pdf')) return 'application/pdf';
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) return 'image/jpeg';
    if (lower.endsWith('.webp')) return 'image/webp';
    return defaultType;
  }

  /// Valida se o tamanho do ficheiro respeita o limite máximo em MB.
  static bool isWithinSizeLimit(int lengthInBytes, {required int maxMegabytes}) {
    return lengthInBytes > 0 && lengthInBytes <= maxMegabytes * 1024 * 1024;
  }

  /// Abre apenas URLs HTTPS válidos, bloqueando esquemas potencialmente perigosos (javascript:, file:, etc.).
  static Future<void> launchSafeHttpsUrl(
    BuildContext context,
    String? rawUrl,
  ) async {
    final Uri? uri = rawUrl != null ? Uri.tryParse(rawUrl.trim()) : null;
    if (uri == null || uri.scheme.toLowerCase() != 'https' || uri.host.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Endereço do documento inválido ou inseguro.'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    final bool launched = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não foi possível abrir o documento.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}
