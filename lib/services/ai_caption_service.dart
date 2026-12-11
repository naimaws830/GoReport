import 'dart:convert';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;

class AICaptionService {
  static const String _apiUrl = 'https://openrouter.ai/api/v1/chat/completions';
  static const String _apiKey =
      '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';
  // SIMULATED CR-02: model id moved to one named constant
  static const String _model = 'google/gemini-3.5-flash';

  static Future<String> generateCaption(
    XFile imageFile,
    int figureNumber,
  ) async {
    try {
      final bytes = await imageFile.readAsBytes();
      final base64Image = base64Encode(bytes);

      // Determine MIME type
      final extension = imageFile.name.toLowerCase().split('.').last;
      String mimeType;
      switch (extension) {
        case 'png':
          mimeType = 'image/png';
          break;

        default:
          mimeType = 'image/jpeg';
      }

      final response = await http.post(
        Uri.parse(_apiUrl),
        headers: {
          'Authorization': 'Bearer $_apiKey',
          'Content-Type': 'application/json',
          'HTTP-Referer': 'https://your-app.com',
          'X-Title': 'Report Generator App',
        },
        body: jsonEncode({
          'model': _model,
          'messages': [
            {
              'role': 'user',
              'content': [
                {
                  'type': 'text',
                  'text':
                      'Generate a single short caption (maximum 7 words) for this image. Only respond with the caption text, nothing else.',
                },
                {
                  'type': 'image_url',
                  'image_url': {'url': 'data:$mimeType;base64,$base64Image'},
                },
              ],
            },
          ],
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final caption = data['choices'][0]['message']['content']
            .toString()
            .trim();
        return 'Figure $figureNumber: $caption';
      } else {
        throw Exception('API Error: ${response.statusCode} - ${response.body}');
      }
    } catch (e) {
      throw Exception('Failed to generate caption: $e');
    }
  }
}
