import 'package:flutter/material.dart';
import 'package:go_report/types/report.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';
import 'package:printing/printing.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:go_report/services/ai_summary_services.dart';

// --- COLORS ---
const Color primaryGreen = Color(0xFF67E83D);
const Color kDarkBlue = Color(0xFF1E1E2C);
const Color kBlue = Color(0xFF2962FF);
const Color kLightBg = Color(0xFFF8F9FD);

class PublicPreviewReportScreen extends StatefulWidget {
  final SavedReport report;

  const PublicPreviewReportScreen({super.key, required this.report});

  @override
  _PublicPreviewReportScreenState createState() => _PublicPreviewReportScreenState();
}

class _PublicPreviewReportScreenState extends State<PublicPreviewReportScreen> {
  int _currentPage = 1;
  int _totalPages = 8;
  bool _isSaved = false;
  String? _aiSummary;
  bool _isLoadingAISummary = false;

  @override
  void initState() {
    super.initState();
    _isSaved = widget.report.isSaved ?? false;
    _totalPages = widget.report.pages ?? 8;
    _generateAISummary();
  }

  Future<void> _generateAISummary() async {
    setState(() => _isLoadingAISummary = true);
    try {
      final summary = await AISummaryService.generateReportSummaryWithRetry(
        reportTitle: widget.report.reportTitle,
        category: widget.report.category,
        executiveSummary: widget.report.summary,
        objectives: widget.report.objectives,
        activities: widget.report.activities,
        images: [], // Images not available in SavedReport, could be added later if needed
      );
      if (mounted) {
        setState(() => _aiSummary = summary);
      }
    } catch (e) {
      print('Error generating AI summary: $e');
      // Don't show error to user, just don't display the summary
    } finally {
      if (mounted) {
        setState(() => _isLoadingAISummary = false);
      }
    }
  }

  void _toggleSave() {
    setState(() {
      _isSaved = !_isSaved;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(_isSaved ? 'Report saved' : 'Report removed from saved'),
        duration: const Duration(seconds: 2),
        backgroundColor: kDarkBlue,
      ),
    );
  }

  void _downloadReport() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Downloading report...'),
        duration: Duration(seconds: 2),
        backgroundColor: primaryGreen,
      ),
    );
  }

  // --- UPDATED SHARE FUNCTION WITH URL ---
  void _shareReport() async {
    try {
      final String reportId = widget.report.id ?? '0';
      final String reportTitle = widget.report.reportTitle ?? 'Report';
      final String reportAuthor = widget.report.author ?? 'Unknown';
      final String reportDescription = widget.report.summary ?? 'No description available';
      
      // Mock URL generation (Replace with your actual website/deep link scheme later)
      final String reportUrl = 'https://goreport.app/view/$reportId';

      final String shareText = '''
📄 $reportTitle

👤 Author: $reportAuthor
📅 Created: ${widget.report.createdAt ?? 'N/A'}
⬇️ Downloads: ${widget.report.downloads ?? 0}

$reportDescription

🔗 View full report here:
$reportUrl

Shared via GoReport
''';

      await Share.share(
        shareText,
        subject: reportTitle, // Subject is used by email apps
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to share report: $e'),
            duration: const Duration(seconds: 2),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _printReport() async {
    try {
      final pdf = pw.Document();

      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          build: (pw.Context context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  widget.report.reportTitle ?? 'Report',
                  style: pw.TextStyle(
                    fontSize: 24,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 20),
                pw.Text('Author: ${widget.report.author ?? 'Unknown'}'),
                pw.Text('Created: ${widget.report.createdAt ?? 'N/A'}'),
                pw.Text('Status: ${widget.report.status ?? 'N/A'}'),
                pw.Text('Downloads: ${widget.report.downloads ?? 0}'),
                pw.Text('Visibility: ${widget.report.visibility ?? 'Public'}'),
                pw.SizedBox(height: 20),
                pw.Divider(),
                pw.SizedBox(height: 20),
                pw.Text(
                  'Description',
                  style: pw.TextStyle(
                    fontSize: 16,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 10),
                pw.Text(
                  widget.report.summary ?? 'No description available',
                  style: const pw.TextStyle(fontSize: 12),
                ),
                pw.SizedBox(height: 30),
                pw.Divider(),
                pw.SizedBox(height: 10),
                pw.Text(
                  'Generated by GoReport\nhttps://goreport.app',
                  style: const pw.TextStyle(
                    fontSize: 10,
                    color: PdfColors.grey,
                  ),
                ),
              ],
            );
          },
        ),
      );

      await Printing.layoutPdf(
        onLayout: (PdfPageFormat format) async => pdf.save(),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to print report: $e'),
            duration: const Duration(seconds: 2),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kLightBg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: kDarkBlue),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'View Report',
          style: GoogleFonts.poppins(
            color: kDarkBlue,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(
              _isSaved ? Icons.bookmark : Icons.bookmark_border,
              color: _isSaved ? primaryGreen : kDarkBlue,
            ),
            onPressed: _toggleSave,
          ),
          PopupMenuButton(
            icon: const Icon(Icons.more_vert, color: kDarkBlue),
            itemBuilder: (context) => [
              PopupMenuItem(
                onTap: _shareReport,
                child: const Row(
                  children: [
                    Icon(Icons.share, size: 20),
                    SizedBox(width: 12),
                    Text('Share'),
                  ],
                ),
              ),
              PopupMenuItem(
                onTap: _printReport,
                child: const Row(
                  children: [
                    Icon(Icons.print, size: 20),
                    SizedBox(width: 12),
                    Text('Print'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildReportHeader(),
            const SizedBox(height: 20),
            _buildReportMetadata(),
            const SizedBox(height: 20),
            if (_isLoadingAISummary)
              _buildAILoadingIndicator()
            else if (_aiSummary != null && _aiSummary!.isNotEmpty)
              _buildAISummary(),
            if (_aiSummary != null && _aiSummary!.isNotEmpty)
              const SizedBox(height: 20),
            _buildActionButtons(),
            const SizedBox(height: 24),
            _buildDocumentPreview(),
            const SizedBox(height: 20),
            _buildTags(),
          ],
        ),
      ),
    );
  }

  Widget _buildReportHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.report.reportTitle ?? 'Report Title',
          style: GoogleFonts.poppins(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: kDarkBlue,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          widget.report.summary ??
              'Comprehensive analysis and research findings from extensive data collection, user interviews, and market analysis sessions.',
          style: GoogleFonts.poppins(
            fontSize: 14,
            color: Colors.grey[600],
            height: 1.5,
          ),
        ),
      ],
    );
  }

  Widget _buildReportMetadata() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildMetadataItem(
              Icons.calendar_today,
              'Created',
              widget.report.createdAt.toString() ?? 'Jan 11, 2025',
            ),
          ),
          Container(
            width: 1,
            height: 40,
            color: Colors.grey[300],
          ),
          Expanded(
            child: _buildMetadataItem(
              Icons.person_outline,
              'Author',
              widget.report.author ?? 'Raynold K',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetadataItem(IconData icon, String label, String value) {
    return Column(
      children: [
        Icon(icon, color: kBlue, size: 20),
        const SizedBox(height: 4),
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 11,
            color: Colors.grey[600],
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: GoogleFonts.poppins(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: kDarkBlue,
          ),
        ),
      ],
    );
  }

  Widget _buildActionButtons() {
    return Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            onPressed: _downloadReport,
            icon: const Icon(Icons.download),
            label: Text(
              'Download',
              style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryGreen,
              foregroundColor: kDarkBlue,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        OutlinedButton(
          onPressed: _shareReport,
          style: OutlinedButton.styleFrom(
            foregroundColor: kDarkBlue,
            padding: const EdgeInsets.all(14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            side: BorderSide(color: Colors.grey[300]!),
          ),
          child: const Icon(Icons.share),
        ),
        const SizedBox(width: 8),
        OutlinedButton(
          onPressed: _printReport,
          style: OutlinedButton.styleFrom(
            foregroundColor: kDarkBlue,
            padding: const EdgeInsets.all(14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            side: BorderSide(color: Colors.grey[300]!),
          ),
          child: const Icon(Icons.print),
        ),
      ],
    );
  }

  Widget _buildDocumentPreview() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Document Preview',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: kDarkBlue,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: primaryGreen.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Page 1 of $_totalPages',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: kDarkBlue,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: Colors.grey[200]),
          Container(
            height: 400,
            padding: const EdgeInsets.all(20),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.description_outlined,
                    size: 80,
                    color: Colors.grey[300],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Document Preview',
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Click download to view full document',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      color: Colors.grey[500],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Divider(height: 1, color: Colors.grey[200]),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  onPressed: _currentPage > 1
                      ? () {
                          setState(() {
                            _currentPage--;
                          });
                        }
                      : null,
                  icon: const Icon(Icons.chevron_left),
                  color: kDarkBlue,
                  disabledColor: Colors.grey[300],
                ),
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: kLightBg,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '$_currentPage',
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: kDarkBlue,
                    ),
                  ),
                ),
                Text(
                  ' / $_totalPages',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                ),
                const SizedBox(width: 12),
                IconButton(
                  onPressed: _currentPage < _totalPages
                      ? () {
                          setState(() {
                            _currentPage++;
                          });
                        }
                      : null,
                  icon: const Icon(Icons.chevron_right),
                  color: kDarkBlue,
                  disabledColor: Colors.grey[300],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTags() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Tags',
          style: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: kDarkBlue,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _buildTag('Report', Colors.green[100]!, Colors.green[700]!),
            const SizedBox(width: 8),
            _buildTag('Q4 2024', Colors.yellow[100]!, Colors.yellow[800]!),
            const SizedBox(width: 8),
            _buildTag('Published', Colors.orange[100]!, Colors.orange[700]!),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.blue[50],
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              const Icon(Icons.info_outline, color: kBlue, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Annual Report',
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    color: kDarkBlue,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAISummary() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.smart_toy,
                color: primaryGreen,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'AI Summary',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: kDarkBlue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            _aiSummary!,
            style: GoogleFonts.poppins(
              fontSize: 14,
              color: Colors.grey[700],
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAILoadingIndicator() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.smart_toy,
                color: primaryGreen,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'AI Summary',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: kDarkBlue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF67E83D)),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'Generating AI summary...',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTag(String label, Color bgColor, Color textColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        label,
        style: GoogleFonts.poppins(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
      ),
    );
  }
}