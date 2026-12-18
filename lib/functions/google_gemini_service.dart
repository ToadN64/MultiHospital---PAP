import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class GoogleGeminiService {
  final String apiKey;

  GoogleGeminiService(this.apiKey);

  Future<String> sendMessage(String message) async {
    final String trimmed = message.trim();
    if (trimmed.isEmpty) {
      throw Exception('A mensagem não pode estar vazia.');
    }
    if (apiKey.trim().isEmpty) {
      throw Exception('Chave da API Gemini não configurada.');
    }

    try {
      final Uri url = Uri.https(
        'generativelanguage.googleapis.com',
        '/v1beta/models/gemini-pro:generateContent',
      );
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'x-goog-api-key': apiKey.trim(),
        },
        body: jsonEncode({
          'contents': [
            {
              'parts': [
                {'text': trimmed}
              ]
            }
          ]
        }),
      );

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        return responseData['candidates'][0]['content']['parts'][0]['text'];
      } else {
        debugPrint('Erro Gemini HTTP ${response.statusCode}');
        throw Exception('Não foi possível obter resposta do assistente.');
      }
    } catch (e) {
      debugPrint('Falha ao comunicar com Google Gemini: $e');
      throw Exception('Não foi possível comunicar com o assistente.');
    }
  }
}
