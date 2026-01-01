import 'dart:convert';
import 'package:http/http.dart' as http;

class AISummaryService {
  static const String _baseUrl =
      'https://openrouter.ai/api/v1/chat/completions';
  static const String _model = 'openai/gpt-oss-20b';

  static const String _apiKey =
      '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';

  static const String _systemPrompt = '''
You are a professional report summarization assistant. Your purpose is to create concise, informative summaries of complete project reports.

Your tasks:
1. Analyze all aspects of the report (title, category, summary, objectives, activities, images)
2. Create a comprehensive but concise summary (2-3 paragraphs maximum)
3. Capture the essence of what the project is about
4. Highlight key achievements and activities
5. Maintain a professional and clear tone
6. Focus on the most important information
7. Make it suitable for quick reading and understanding

Guidelines:
- Keep the summary between 150-250 words
- Use professional language
- Be objective and factual
- Include measurable outcomes when available
- Make it engaging and informative
- Suitable for public display and search results
''';

  /// Generate a comprehensive AI summary of the entire report
  /// This summary will be saved as a separate field in Firestore
  static Future<String?> generateReportSummary({
    required String reportTitle,
    required String? category,
    required String executiveSummary,
    required List<String> objectives,
    required List<Map<String, dynamic>> activities,
    List<Map<String, dynamic>>? images,
  }) async {
    try {
      // Build a structured representation of the report
      final objectivesText = objectives
          .where((obj) => obj.isNotEmpty)
          .map((obj) => '- $obj')
          .join('\n');

      final activitiesText = activities
          .where(
            (activity) =>
        (activity['name'] ?? '').toString().isNotEmpty ||
            (activity['description'] ?? '').toString().isNotEmpty,
      )
          .map((activity) {
        final name = activity['name']?.toString() ?? 'Unnamed Activity';
        final description = activity['description']?.toString() ?? '';
        final date = activity['date']?.toString() ?? '';
        return '- $name${description.isNotEmpty ? ": $description" : ""}${date.isNotEmpty ? " (Date: $date)" : ""}';
      })
          .join('\n');

      final imagesText = images != null && images.isNotEmpty
          ? images
          .map((img) {
        final caption = img['caption']?.toString() ?? '';
        return caption.isNotEmpty ? '- Image: $caption' : '';
      })
          .where((text) => text.isNotEmpty)
          .join('\n')
          : '';

      final userPrompt =
      '''
Create a comprehensive summary of the following project report. This summary will be used for quick previews, search results, and public display.

Project Title: $reportTitle
Category: ${category ?? 'Not specified'}

Executive Summary:
${executiveSummary.isNotEmpty ? executiveSummary : 'No executive summary provided'}

Objectives:
${objectivesText.isNotEmpty ? objectivesText : 'No objectives specified'}

Activities:
${activitiesText.isNotEmpty ? activitiesText : 'No activities specified'}

${imagesText.isNotEmpty ? 'Visual Documentation:\n$imagesText' : ''}

Please provide a concise, comprehensive summary (150-250 words) that:
1. Captures the essence of the entire report
2. Highlights the main purpose and goals
3. Summarizes key activities and their outcomes
4. Emphasizes the project's impact or significance
5. Is suitable for public display and quick understanding

Write in a professional, clear, and engaging manner. This summary should give readers a complete overview of the report without needing to read the full document.
''';

      final aiSummary = await _getAIResponse(userPrompt);

      // Return null if there was an error
      if (aiSummary.startsWith('Error:') || aiSummary.startsWith('Sorry,')) {
        print('AI Summary generation failed: $aiSummary');
        return null;
      }

      return aiSummary;
    } catch (e) {
      print('Error in generateReportSummary: $e');
      return null;
    }
  }

  /// Generate AI summary with retry logic
  static Future<String?> generateReportSummaryWithRetry({
    required String reportTitle,
    required String? category,
    required String executiveSummary,
    required List<String> objectives,
    required List<Map<String, dynamic>> activities,
    List<Map<String, dynamic>>? images,
    int maxRetries = 2,
  }) async {
    for (int attempt = 0; attempt < maxRetries; attempt++) {
      try {
        final summary = await generateReportSummary(
          reportTitle: reportTitle,
          category: category,
          executiveSummary: executiveSummary,
          objectives: objectives,
          activities: activities,
          images: images,
        );

        if (summary != null) {
          return summary;
        }

        // Wait before retrying
        if (attempt < maxRetries - 1) {
          await Future.delayed(Duration(seconds: 2));
        }
      } catch (e) {
        print('Attempt ${attempt + 1} failed: $e');
        if (attempt == maxRetries - 1) {
          return null;
        }
      }
    }
    return null;
  }

  /// Core method to get AI response
  static Future<String> _getAIResponse(String userPrompt) async {
    try {
      final messages = <Map<String, dynamic>>[
        {'role': 'system', 'content': _systemPrompt},
        {'role': 'user', 'content': userPrompt},
      ];

      final requestBody = {
        'model': _model,
        'messages': messages,
        'max_tokens': 500,
        'temperature': 0.7,
      };

      print('Generating AI summary for report...');
      print('Model: $_model');

      final response = await http
          .post(
        Uri.parse(_baseUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_apiKey',
        },
        body: jsonEncode(requestBody),
      )
          .timeout(
        const Duration(seconds: 30),
        onTimeout: () {
          throw Exception('Request timeout');
        },
      );

      print('AI Summary Response status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final content = data['choices']?[0]?['message']?['content'];

        if (content != null && content.toString().isNotEmpty) {
          return content.toString();
        }

        return 'Sorry, I could not generate a summary.';
      } else {
        final errorData = jsonDecode(response.body);
        final errorMessage = errorData['error']?['message'] ?? 'Unknown error';
        print('API Error: ${response.statusCode} - $errorMessage');
        return 'Error: $errorMessage';
      }
    } catch (e) {
      print('AISummaryService Error: $e');
      return 'Sorry, I encountered an error while generating the summary.';
    }
  }

  /// Generate a fallback summary if AI fails
  /// This creates a simple summary from the report data
  static String generateFallbackSummary({
    required String reportTitle,
    required String? category,
    required String executiveSummary,
    required List<String> objectives,
    required List<Map<String, dynamic>> activities,
  }) {
    final parts = <String>[];

    // Add title and category
    parts.add('$reportTitle${category != null ? " - $category" : ""}.');

    // Add executive summary if available
    if (executiveSummary.isNotEmpty) {
      // Take first 150 characters of executive summary
      final shortSummary = executiveSummary.length > 150
          ? '${executiveSummary.substring(0, 150)}...'
          : executiveSummary;
      parts.add(shortSummary);
    }

    // Add objectives count
    final validObjectives = objectives.where((obj) => obj.isNotEmpty).length;
    if (validObjectives > 0) {
      parts.add(
        'This report outlines $validObjectives key objective${validObjectives > 1 ? "s" : ""}.',
      );
    }

    // Add activities count
    final validActivities = activities
        .where((activity) => (activity['name'] ?? '').toString().isNotEmpty)
        .length;
    if (validActivities > 0) {
      parts.add(
        'It documents $validActivities activit${validActivities > 1 ? "ies" : "y"}.',
      );
    }

    return parts.join(' ');
  }
}