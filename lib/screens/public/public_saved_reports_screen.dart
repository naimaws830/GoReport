import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// --- IMPORTS ---
// Make sure these match your project structure
import '../../types/report.dart'; 
import 'public_preview_report.dart'; 

// --- COLORS ---
const Color primaryGreen = Color(0xFF67E83D);
const Color kDarkBlue = Color(0xFF1E1E2C);
const Color kBlue = Color(0xFF2962FF);
const Color kLightBg = Color(0xFFF8F9FD);

class PublicSavedReportsScreen extends StatefulWidget {
  // 1. Accept the filtered data (only saved items) and the toggle function
  final List<SavedReport> savedReports;
  final Function(String) onToggleSave;

  const PublicSavedReportsScreen({
    super.key, 
    required this.savedReports, 
    required this.onToggleSave
  });

  @override
  _PublicSavedReportsScreenState createState() =>
      _PublicSavedReportsScreenState();
}

// Sorting Enum
enum SortOption { newest, oldest, aToZ, zToA }

class _PublicSavedReportsScreenState extends State<PublicSavedReportsScreen> {
  String _selectedFilter = 'All';
  String _searchQuery = '';
  SortOption _currentSort = SortOption.newest; 
  final TextEditingController _searchController = TextEditingController();

  // Dynamic filters based on available data
  List<String> _filters = ['All'];

  // Keep local state for expansion
  final Set<String> _expandedIds = {};

  @override
  void initState() {
    super.initState();
    _generateFilters();
  }

  // Ensure filters update if the parent passes a new list (e.g., after unsaving)
  @override
  void didUpdateWidget(PublicSavedReportsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.savedReports != oldWidget.savedReports) {
      _generateFilters();
    }
  }

  void _generateFilters() {
    Set<String> categories = {'All'};
    for (var report in widget.savedReports) {
      if (report.category.isNotEmpty) {
        categories.add(report.category);
      }
    }
    setState(() {
      _filters = categories.toList();
      // Reset filter if the selected category no longer exists
      if (!_filters.contains(_selectedFilter)) {
        _selectedFilter = 'All';
      }
    });
  }

  List<SavedReport> get _filteredReports {
    // 1. Filter
    var reports = widget.savedReports.where((report) {
      bool matchesFilter =
          _selectedFilter == 'All' || report.category == _selectedFilter;
      bool matchesSearch = _searchQuery.isEmpty ||
          report.reportTitle
              .toString()
              .toLowerCase()
              .contains(_searchQuery.toLowerCase()) ||
          report.author
              .toString()
              .toLowerCase()
              .contains(_searchQuery.toLowerCase());
      return matchesFilter && matchesSearch;
    }).toList();

    // 2. Sort
    reports.sort((a, b) {
      switch (_currentSort) {
        case SortOption.newest:
          // Handle potential nulls
          if (b.createdAt == null) return -1;
          if (a.createdAt == null) return 1;
          return b.createdAt!.compareTo(a.createdAt!); 
        case SortOption.oldest:
          if (a.createdAt == null) return -1;
          if (b.createdAt == null) return 1;
          return a.createdAt!.compareTo(b.createdAt!); 
        case SortOption.aToZ:
          return a.reportTitle.compareTo(b.reportTitle);
        case SortOption.zToA:
          return b.reportTitle.compareTo(a.reportTitle);
      }
    });

    return reports;
  }

  void _handleToggleSave(String reportId) {
    // 1. Call the parent function to update the master list/database
    widget.onToggleSave(reportId);
    
    // 2. Feedback
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Removed from collection'),
        backgroundColor: kDarkBlue,
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: 1),
      ),
    );
  }

  void _toggleExpandReport(String reportId) {
    setState(() {
      if (_expandedIds.contains(reportId)) {
        _expandedIds.remove(reportId);
      } else {
        _expandedIds.add(reportId);
      }
    });
  }

  void _clearFilters() {
    setState(() {
      _selectedFilter = 'All';
      _searchQuery = '';
      _searchController.clear();
      _currentSort = SortOption.newest; 
    });
  }

  String _formatDate(dynamic date) {
    if (date == null) return 'Unknown Date';
    return date.toString().split(' ')[0]; // Returns YYYY-MM-DD
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kLightBg,
      body: SafeArea(
        child: Column(
          children: [
            // Sticky Header Section
            Container(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              color: kLightBg,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(),
                  const SizedBox(height: 20),
                  _buildSearchBar(),
                  const SizedBox(height: 20),
                  _buildFilterAndSortHeader(),
                  const SizedBox(height: 12),
                ],
              ),
            ),
            // Horizontal Filter List
            SizedBox(
              height: 40,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                scrollDirection: Axis.horizontal,
                itemCount: _filters.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  return _buildFilterChip(_filters[index]);
                },
              ),
            ),
            const SizedBox(height: 16),
            // Main List
            Expanded(child: _buildReportsList()),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Text(
      'Saved Reports',
      style: GoogleFonts.poppins(
        fontSize: 28,
        fontWeight: FontWeight.bold,
        color: kDarkBlue,
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: kDarkBlue.withOpacity(0.05),
            blurRadius: 15,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: TextField(
        controller: _searchController,
        onChanged: (value) => setState(() => _searchQuery = value),
        decoration: InputDecoration(
          hintText: 'Search title, author...',
          hintStyle: GoogleFonts.poppins(color: Colors.grey[400], fontSize: 14),
          prefixIcon: Icon(Icons.search, color: Colors.grey[400]),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: Icon(Icons.close, color: Colors.grey[400]),
                  onPressed: _clearFilters,
                )
              : null,
          border: InputBorder.none,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
      ),
    );
  }

  Widget _buildFilterAndSortHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          '${_filteredReports.length} Saved Items',
          style: GoogleFonts.poppins(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Colors.grey[600],
          ),
        ),
        
        // SORT DROPDOWN
        PopupMenuButton<SortOption>(
          onSelected: (SortOption result) {
            setState(() {
              _currentSort = result;
            });
          },
          color: Colors.white,
          elevation: 4,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.grey[300]!),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.sort_rounded, size: 16, color: kDarkBlue),
                const SizedBox(width: 6),
                Text(
                  _getSortLabel(_currentSort),
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: kDarkBlue,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(Icons.keyboard_arrow_down, size: 16, color: Colors.grey[500]),
              ],
            ),
          ),
          itemBuilder: (BuildContext context) => <PopupMenuEntry<SortOption>>[
            _buildSortMenuItem(SortOption.newest, 'Newest First'),
            _buildSortMenuItem(SortOption.oldest, 'Oldest First'),
            _buildSortMenuItem(SortOption.aToZ, 'Title (A-Z)'),
            _buildSortMenuItem(SortOption.zToA, 'Title (Z-A)'),
          ],
        ),
      ],
    );
  }

  String _getSortLabel(SortOption option) {
    switch (option) {
      case SortOption.newest: return 'Newest';
      case SortOption.oldest: return 'Oldest';
      case SortOption.aToZ: return 'A-Z';
      case SortOption.zToA: return 'Z-A';
    }
  }

  PopupMenuItem<SortOption> _buildSortMenuItem(SortOption value, String text) {
    final isSelected = _currentSort == value;
    return PopupMenuItem<SortOption>(
      value: value,
      child: Text(
        text,
        style: GoogleFonts.poppins(
          fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
          color: isSelected ? kBlue : kDarkBlue,
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label) {
    final isSelected = _selectedFilter == label;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        setState(() => _selectedFilter = label);
      },
      selectedColor: primaryGreen,
      backgroundColor: Colors.white,
      side: BorderSide(
        color: isSelected ? Colors.transparent : Colors.grey[200]!,
      ),
      labelStyle: GoogleFonts.poppins(
        color: isSelected ? kDarkBlue : Colors.grey[600],
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
        fontSize: 13,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      showCheckmark: false,
    );
  }

  Widget _buildReportsList() {
    if (_filteredReports.isEmpty) {
      return _buildEmptyState();
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      itemCount: _filteredReports.length,
      itemBuilder: (context, index) {
        final report = _filteredReports[index];
        return _buildReportCard(report);
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.bookmark_border, size: 64, color: Colors.grey[300]),
          const SizedBox(height: 16),
          Text(
            widget.savedReports.isEmpty 
              ? 'No saved reports yet' 
              : 'No matching reports',
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: Colors.grey[600],
            ),
          ),
          if (widget.savedReports.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: TextButton(
                onPressed: _clearFilters,
                child: Text(
                  'Clear Filters',
                  style: GoogleFonts.poppins(
                      color: kBlue, fontWeight: FontWeight.w600),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildReportCard(SavedReport report) {
    // Check local expansion state
    final isExpanded = _expandedIds.contains(report.id);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: isExpanded
            ? Border.all(color: primaryGreen, width: 1.5)
            : Border.all(color: Colors.transparent, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: kDarkBlue.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () => _toggleExpandReport(report.id),
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          margin: const EdgeInsets.only(bottom: 8),
                          decoration: BoxDecoration(
                            color:
                                _getStatusColor(report.status).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            report.status.toUpperCase(),
                            style: GoogleFonts.poppins(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: _getStatusColor(report.status),
                            ),
                          ),
                        ),
                        Text(
                          report.reportTitle,
                          style: GoogleFonts.poppins(
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                            color: kDarkBlue,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${report.author} • ${report.category}',
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            color: Colors.grey[500],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    children: [
                      IconButton(
                        icon: const Icon(
                          Icons.bookmark, // Always filled here, clicking removes it
                          color: primaryGreen, 
                        ),
                        onPressed: () => _handleToggleSave(report.id),
                      ),
                      AnimatedRotation(
                        turns: isExpanded ? 0.5 : 0,
                        duration: const Duration(milliseconds: 200),
                        child: Icon(Icons.keyboard_arrow_down,
                            color: Colors.grey[400]),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          AnimatedCrossFade(
            firstChild: const SizedBox.shrink(),
            secondChild: _buildExpandedContent(report),
            crossFadeState: isExpanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 300),
          ),
        ],
      ),
    );
  }

  Widget _buildExpandedContent(SavedReport report) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Divider(color: Colors.grey[100]),
          const SizedBox(height: 8),
          _buildDetailRow('Created', _formatDate(report.createdAt), Icons.calendar_today),
          _buildDetailRow('Visibility', report.visibility, Icons.visibility_outlined),
          _buildDetailRow('Downloads', '${report.downloads}', Icons.download),
          if (report.summary != null && report.summary!.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              report.summary!,
              style: GoogleFonts.poppins(
                fontSize: 13,
                color: Colors.grey[600],
                height: 1.5,
              ),
            ),
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                 Navigator.push(
                   context,
                   MaterialPageRoute(
                     builder: (context) => PublicPreviewReportScreen(report: report),
                   ),
                 );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: kDarkBlue,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                'View Full Report',
                style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 16, color: Colors.grey[400]),
          const SizedBox(width: 10),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  label,
                  style: GoogleFonts.poppins(
                      fontSize: 13, color: Colors.grey[600]),
                ),
                Text(
                  value,
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: kDarkBlue,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'Published':
        return Colors.green;
      case 'Progress':
      case 'Ongoing':
        return kBlue;
      case 'Draft':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}