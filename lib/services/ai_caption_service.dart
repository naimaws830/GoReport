import 'dart:convert';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;

class AICaptionService {
  static const String _apiUrl = 'https://openrouter.ai/api/v1/chat/completions';
  static const String _apiKey =
       String.fromEnvironment('OPENROUTER_API_KEY');

  static Future<String> generateCaption(
    XFile imageFile,
    int figureNumber,
  ) async {
    if (_apiKey.isEmpty) {
      throw Exception(
        'OpenRouter API key is missing. '
        'Run the app with --dart-define=OPENROUTER_API_KEY=YOUR_KEY.',
      );
    }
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
          'model': 'google/gemini-2.0-flash-001',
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
