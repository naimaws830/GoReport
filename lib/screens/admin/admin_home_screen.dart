import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:math'; // For PI calculations in charts
import 'package:shimmer/shimmer.dart'; // For loading skeleton effect
import 'package:google_fonts/google_fonts.dart'; // For custom typography
import 'package:intl/intl.dart'; // For date formatting

// --- FIREBASE IMPORTS ---
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// --- SCREENS IMPORTS ---
import 'admin_profile_screen.dart';
import 'admin_program_schedule.dart';
import 'admin_notification_screen.dart';
import 'admin_reports_backlog_screen.dart';
import 'admin_create_report_screen.dart';

// --- LOCALIZATION IMPORTS ---
import '../common/change_language_screen.dart';
import '../../services/language_service.dart';

// --- CONSTANTS & THEME ---
const Color kPrimaryGreen = Color(0xFF67E83D); 
const Color kDarkBlue = Color(0xFF1E1E2C);     
const Color kCyan = Color(0xFF00BFA5);         
const Color kOrange = Color(0xFFFFA726);       
const Color kYellow = Color(0xFFFFD54F);       
const Color kLightBg = Color(0xFFF8F9FD);      
const Color kRed = Color(0xFFFF5252);

/// The Main Dashboard Screen for the Admin User.
class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  _AdminHomeScreenState createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen>
    with SingleTickerProviderStateMixin {
  
  // -- State Variables --
  int _selectedIndex = 0; 
  bool _isLoading = true; 

  // -- User & Greeting State --
  String _userName = 'Admin';
  String _greeting = 'Hello';

  // -- Real Data Variables --
  List<Map<String, dynamic>> _recentReports = [];
  Map<String, int> _statusCounts = {
    'Total': 0,
    'Published': 0,
    'Draft': 0,
    'Ongoing': 0,
  };
  Map<String, int> _categoryCounts = {};
  Map<int, int> _monthlyCounts = {}; // Key: Month Index (1-12), Value: Count

  @override
  void initState() {
    super.initState();
    _setGreeting();
    _fetchUserData();
    _fetchDashboardData();
  }

  // --- LOGIC: TIME GREETING ---
  void _setGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) {
      setState(() => _greeting = 'Good Morning');
    } else if (hour < 17) {
      setState(() => _greeting = 'Good Afternoon');
    } else {
      setState(() => _greeting = 'Good Evening');
    }
  }

  // --- LOGIC: FETCH USER DATA ---
  Future<void> _fetchUserData() async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        DocumentSnapshot userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();

        if (userDoc.exists) {
          Map<String, dynamic> data = userDoc.data() as Map<String, dynamic>;
          if (mounted) {
            setState(() {
              _userName = data['fullName'] ?? 
                          data['name'] ?? 
                          user.displayName?.split(' ')[0] ?? 
                          'Admin';
            });
          }
        }
      } catch (e) {
        debugPrint("Error fetching user name: $e");
      }
    }
  }

  // --- LOGIC: FETCH DASHBOARD DATA ---
  Future<void> _fetchDashboardData() async {
    setState(() => _isLoading = true);
    try {
      final QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collection('reports')
          .orderBy('createdAt', descending: true)
          .get();

      final docs = snapshot.docs;
      
      // 1. Calculate Status Counts
      int published = 0;
      int draft = 0;
      int ongoing = 0;

      // 2. Calculate Category & Monthly Counts
      Map<String, int> cats = {};
      Map<int, int> months = {};

      for (var doc in docs) {
        final data = doc.data() as Map<String, dynamic>;
        
        // Status determination logic
        bool isActive = data['isActive'] ?? false;
        String status = data['status'] ?? 'Draft';
        
        // Sync counters
        if (isActive || status.toLowerCase() == 'published') {
          published++;
        } else if (status.toLowerCase() == 'ongoing') {
          ongoing++;
        } else {
          draft++;
        }

        // Category
        String category = (data['category'] ?? 'Uncategorized').toString();
        cats[category] = (cats[category] ?? 0) + 1;

        // Month (for Bar Chart)
        if (data['createdAt'] != null) {
          DateTime date = (data['createdAt'] as Timestamp).toDate();
          if (date.year == DateTime.now().year) {
            months[date.month] = (months[date.month] ?? 0) + 1;
          }
        }
      }

      // 3. Process Recent Reports (Top 3)
      List<Map<String, dynamic>> recent = docs.take(3).map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        
        // Determine status string for UI
        bool isActive = data['isActive'] ?? false;
        String statusLabel = isActive ? 'Published' : (data['status'] ?? 'Draft');

        return {
          "id": doc.id,
          "title": data['reportTitle'] ?? data['title'] ?? 'Untitled',
          "type": data['category'] ?? 'General',
          "status": statusLabel,
          "date": _formatDate(data['createdAt']),
          "downloads": data['downloads'] ?? 0,
          "visibility": isActive ? 'Public' : 'Team',
          "isActive": isActive,
          "isExpanded": false,
          // Store raw data for editing
          "raw_description": data['description'],
          "raw_author": data['authorName'],
        };
      }).toList();

      if (mounted) {
        setState(() {
          _statusCounts = {
            'Total': docs.length,
            'Published': published,
            'Draft': draft,
            'Ongoing': ongoing,
          };
          _categoryCounts = cats;
          _monthlyCounts = months;
          _recentReports = recent;
          _isLoading = false;
        });
      }

    } catch (e) {
      debugPrint("Error fetching dashboard data: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _formatDate(dynamic timestamp) {
    if (timestamp == null) return 'N/A';
    try {
      if (timestamp is Timestamp) {
        return DateFormat('dd/MM/yyyy').format(timestamp.toDate());
      }
      return timestamp.toString();
    } catch (e) {
      return 'N/A';
    }
  }

  // --- NAVIGATION & ACTIONS ---
  void _onItemTapped(int index) {
    if (index == 2) return;
    setState(() => _selectedIndex = index);
  }

  void _showReportModal({Map<String, dynamic>? existingData}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true, 
      backgroundColor: Colors.transparent,
      builder: (ctx) => CreateReport(existingReportData: existingData),
    ).then((_) => _fetchDashboardData()); // Refresh on close
  }

  // ==========================
  //      MAIN BUILD
  // ==========================
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Language>(
      valueListenable: languageNotifier,
      builder: (context, language, child) {
        String t(String key) => AppLocalizations.t(key, language.languageCode);

        return Scaffold(
          backgroundColor: kLightBg,
          
          body: IndexedStack(
            index: _selectedIndex,
            children: [
              // Tab 0: Dashboard Home
              SafeArea(
                child: _isLoading 
                    ? _buildSkeletonLoader() 
                    : RefreshIndicator(
                        onRefresh: _fetchDashboardData,
                        color: kPrimaryGreen,
                        child: _buildDashboard(t),
                      ),
              ), 
              
              // Tab 1: All Reports List
              const ReportsBacklogScreen(), 
              
              // Tab 2: Placeholder
              const SizedBox.shrink(), 
              
              // Tab 3: Documentation
              const ProgramSchedule(enableBackButton: false), 
              
              // Tab 4: Profile & Settings
              const ProfileScreen(),
            ],
          ),
          
          floatingActionButton: BouncyBtn(
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const CreateReport()),
              );
              _fetchDashboardData(); // Refresh on return
            },
            child: Container(
              height: 60, width: 60,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: kPrimaryGreen,
                boxShadow: [
                  BoxShadow(
                    color: kPrimaryGreen.withOpacity(0.4), 
                    blurRadius: 15, 
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: const Icon(Icons.add_rounded, color: Colors.white, size: 32),
            ),
          ),
          floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
          
          bottomNavigationBar: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.1), 
                  blurRadius: 20, 
                  offset: const Offset(0, -5),
                ),
              ],
            ),
            child: BottomNavigationBar(
              currentIndex: _selectedIndex,
              onTap: _onItemTapped,
              type: BottomNavigationBarType.fixed,
              backgroundColor: Colors.transparent,
              elevation: 0,
              showSelectedLabels: true,
              showUnselectedLabels: true,
              selectedItemColor: kDarkBlue,
              unselectedItemColor: Colors.grey[400],
              selectedLabelStyle: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 11),
              unselectedLabelStyle: GoogleFonts.poppins(fontSize: 11),
              items: [
                _buildNavItem(Icons.grid_view_rounded, t('home') == 'home' ? 'Home' : t('home'), 0),
                _buildNavItem(Icons.list_alt_rounded, t('list') == 'list' ? 'List' : t('list'), 1),
                const BottomNavigationBarItem(icon: SizedBox(height: 24), label: ""),
                _buildNavItem(Icons.folder_open_rounded, t('docs') == 'docs' ? 'Docs' : t('docs'), 3),
                _buildNavItem(Icons.person_outline_rounded, t('profile') == 'profile' ? 'Profile' : t('profile'), 4),
              ],
            ),
          ),
        );
      }
    );
  }

  BottomNavigationBarItem _buildNavItem(IconData icon, String label, int index) {
    bool isSelected = _selectedIndex == index;
    return BottomNavigationBarItem(
      icon: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutBack,
        margin: const EdgeInsets.only(bottom: 4),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? kPrimaryGreen.withOpacity(0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Icon(
          icon, 
          color: isSelected ? kDarkBlue : Colors.grey[400],
          size: 24,
        ),
      ),
      label: label,
    );
  }

  // ==========================
  //      DASHBOARD VIEW
  // ==========================

  Widget _buildDashboard(Function t) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20),
      physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. HEADER
          FadeInSlide(
            delay: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "$_greeting, $_userName", 
                      style: GoogleFonts.poppins(
                        fontSize: 20, 
                        fontWeight: FontWeight.bold, 
                        color: kDarkBlue,
                      ),
                    ),
                    Text(
                      "LettuBoost Admin", 
                      style: GoogleFonts.poppins(
                        fontSize: 14, 
                        color: Colors.grey[600], 
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                BouncyBtn(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const NotificationScreen()),
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white, 
                      shape: BoxShape.circle, 
                      border: Border.all(color: Colors.grey[200]!),
                      boxShadow: [
                        BoxShadow(color: Colors.grey.withOpacity(0.05), blurRadius: 10),
                      ],
                    ),
                    child: const Icon(Icons.notifications_none_rounded, color: kDarkBlue, size: 26),
                  ),
                )
              ],
            ),
          ),
          
          const SizedBox(height: 25),

          // 2. STATISTICS CARD (REAL DATA)
          FadeInSlide(delay: 1, child: _buildStatisticsCard(t)),
          
          const SizedBox(height: 30),

          // 3. RECENT REPORTS HEADER
          FadeInSlide(
            delay: 2,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  t('recent_reports') == 'recent_reports' ? "Recent Reports" : t('recent_reports'), 
                  style: GoogleFonts.poppins(
                    fontSize: 18, 
                    fontWeight: FontWeight.bold, 
                    color: kDarkBlue,
                  ),
                ),
                BouncyBtn(
                  onTap: () => setState(() => _selectedIndex = 1), // Switch to List Tab
                  child: Text(
                    t('see_all') == 'see_all' ? "See All" : t('see_all'), 
                    style: GoogleFonts.poppins(
                      fontSize: 14, 
                      fontWeight: FontWeight.w600, 
                      color: kPrimaryGreen,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 15),

          // 4. RECENT REPORTS LIST (REAL DATA & PUBLISH LOGIC)
          if (_recentReports.isEmpty)
             _buildEmptyState()
          else
            ListView.builder(
              itemCount: _recentReports.length,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemBuilder: (context, index) => FadeInSlide(
                delay: 3 + (index * 0.5),
                child: _ReportCard(
                  report: _recentReports[index],
                  onToggleActive: () async {
                    // --- PUBLISH / UNPUBLISH LOGIC ---
                    final docId = _recentReports[index]['id'];
                    final bool newStatus = !(_recentReports[index]['isActive'] ?? false);
                    final String newStatusLabel = newStatus ? 'Published' : 'Draft';

                    // 1. Optimistic UI Update
                    setState(() {
                      _recentReports[index]['isActive'] = newStatus;
                      _recentReports[index]['status'] = newStatusLabel;
                      _recentReports[index]['visibility'] = newStatus ? 'Public' : 'Team';
                    });

                    try {
                       // 2. Update Firestore
                       await FirebaseFirestore.instance
                          .collection('reports')
                          .doc(docId)
                          .update({
                            'isActive': newStatus,
                            'status': newStatusLabel, // Also update string status
                          });
                        
                        // 3. Refresh Dashboard Data to sync charts
                        _fetchDashboardData(); 

                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(newStatus ? "Published to Public" : "Reverted to Draft"),
                            backgroundColor: kDarkBlue,
                            duration: const Duration(seconds: 1),
                          )
                        );
                    } catch(e) {
                      // Revert if error
                       setState(() {
                        _recentReports[index]['isActive'] = !newStatus;
                      });
                      debugPrint("Error publishing: $e");
                    }
                  },
                  onExpand: () => setState(() => _recentReports[index]['isExpanded'] = !_recentReports[index]['isExpanded']),
                  onEdit: () {
                    // Pass formatted data back to create screen for editing
                    Map<String, dynamic> editData = {
                      'id': _recentReports[index]['id'],
                      'reportTitle': _recentReports[index]['title'],
                      'description': _recentReports[index]['raw_description'],
                      'category': _recentReports[index]['type'],
                      'status': _recentReports[index]['status'],
                    };
                    _showReportModal(existingData: editData);
                  },
                  onExport: () {}, 
                ),
              ),
            ),
          
          const SizedBox(height: 30),

          // 5. ANALYTICS (REAL DATA)
          FadeInSlide(
            delay: 5,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t('analytics_graph') == 'analytics_graph' ? "Insights & Trends" : t('analytics_graph'), 
                  style: GoogleFonts.poppins(
                    fontSize: 18, 
                    fontWeight: FontWeight.bold, 
                    color: kDarkBlue,
                  ),
                ),
                const SizedBox(height: 15),
                _AnalyticsCard(
                  monthlyCounts: _monthlyCounts,
                  categoryCounts: _categoryCounts,
                  totalReports: _statusCounts['Total'] ?? 1,
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Column(
          children: [
            Icon(Icons.folder_off_outlined, color: Colors.grey[300], size: 50),
            const SizedBox(height: 10),
            Text("No recent reports found", style: GoogleFonts.poppins(color: Colors.grey[500])),
          ],
        ),
      ),
    );
  }

  // ==========================
  //      STATISTICS WIDGET
  // ==========================
  Widget _buildStatisticsCard(Function t) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: kDarkBlue,
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2C2C3E), kDarkBlue],
        ),
        boxShadow: [
          BoxShadow(
            color: kDarkBlue.withOpacity(0.3), 
            blurRadius: 20, 
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          // Donut Chart
          SizedBox(
            width: 100, height: 100,
            child: CustomPaint(
              painter: DonutChartPainter(
                published: _statusCounts['Published'] ?? 0,
                draft: _statusCounts['Draft'] ?? 0,
                ongoing: _statusCounts['Ongoing'] ?? 0,
                total: _statusCounts['Total'] ?? 1,
              ),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      "${_statusCounts['Total']}", 
                      style: GoogleFonts.poppins(
                        fontSize: 24, 
                        fontWeight: FontWeight.bold, 
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      t('total') == 'total' ? "Total" : t('total'), 
                      style: GoogleFonts.poppins(
                        fontSize: 10, 
                        color: Colors.white54,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 30),
          
          // Legend / Stats List
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildLegendItem(kPrimaryGreen, "Published", "${_statusCounts['Published']}"),
                const SizedBox(height: 10),
                _buildLegendItem(kCyan, "Drafts", "${_statusCounts['Draft']}"),
                const SizedBox(height: 10),
                _buildLegendItem(kOrange, "Ongoing", "${_statusCounts['Ongoing']}"),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildLegendItem(Color color, String label, String count) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              width: 8, height: 8, 
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 10),
            Text(
              label, 
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w500, 
                fontSize: 13, 
                color: Colors.white70,
              ),
            ),
          ],
        ),
        Text(
          count, 
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.bold, 
            fontSize: 14, 
            color: Colors.white,
          ),
        ),
      ],
    );
  }

  // ==========================
  //      SKELETON LOADER
  // ==========================
  Widget _buildSkeletonLoader() {
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
               Container(width: 150, height: 30, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8))),
               const CircleAvatar(backgroundColor: Colors.white, radius: 20),
            ]),
            const SizedBox(height: 30),
            Container(width: double.infinity, height: 160, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(30))),
            const SizedBox(height: 30),
            ...List.generate(3, (index) => Padding(
              padding: const EdgeInsets.only(bottom: 16.0),
              child: Container(width: double.infinity, height: 100, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24))),
            )),
          ],
        ),
      ),
    );
  }
}

// ==============================================================================
//    SUB-WIDGETS
// ==============================================================================

// --- REPORT CARD ---
class _ReportCard extends StatelessWidget {
  final Map<String, dynamic> report;
  final VoidCallback onToggleActive;
  final VoidCallback onExpand;
  final VoidCallback onEdit;
  final VoidCallback onExport;

  const _ReportCard({
    required this.report,
    required this.onToggleActive,
    required this.onExpand,
    required this.onEdit,
    required this.onExport,
  });

  @override
  Widget build(BuildContext context) {
    bool isExpanded = report['isExpanded'];
    bool isActive = report['isActive'];

    // Determine visual style based on status
    Color badgeBg;
    Color badgeText;
    String statusLabel = report['status'];
    
    if (statusLabel.toLowerCase() == 'published') {
      badgeBg = const Color(0xFFE8F5E9); 
      badgeText = const Color(0xFF4CAF50);
    } else if (statusLabel.toLowerCase() == 'draft') {
      badgeBg = const Color(0xFFFFF4E5); 
      badgeText = const Color(0xFFFF9800);
    } else {
      badgeBg = Colors.grey[100]!; 
      badgeText = Colors.grey[600]!;
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      curve: Curves.fastOutSlowIn,
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.08), 
            blurRadius: 15, 
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(color: Colors.grey.withOpacity(0.1)),
      ),
      child: Column(
        children: [
          // -- Card Header --
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onExpand,
              borderRadius: BorderRadius.circular(20),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isActive ? kDarkBlue.withOpacity(0.05) : Colors.grey[50], 
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        (report['type'].toString().contains('Project')) ? Icons.folder_zip_rounded : Icons.insert_drive_file_rounded,
                        color: isActive ? kDarkBlue : Colors.grey, 
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            report['title'], 
                            maxLines: 1, 
                            overflow: TextOverflow.ellipsis, 
                            style: GoogleFonts.poppins(
                              fontWeight: FontWeight.w600, 
                              fontSize: 15, 
                              color: kDarkBlue,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Text(report['type'], style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[500])),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 6),
                                child: CircleAvatar(radius: 2, backgroundColor: Colors.grey[300]),
                              ),
                              Text(report['date'], style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[500])),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: isActive, onChanged: (val) => onToggleActive(),
                      activeColor: kPrimaryGreen, 
                      activeTrackColor: kPrimaryGreen.withOpacity(0.2),
                      inactiveThumbColor: Colors.grey[400], 
                      inactiveTrackColor: Colors.grey[200],
                    )
                  ],
                ),
              ),
            ),
          ),
          
          // -- Expanded Detail Section --
          AnimatedSize(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
            child: isExpanded
              ? Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFFFAFAFA), 
                    borderRadius: const BorderRadius.vertical(bottom: Radius.circular(20)),
                    border: Border(top: BorderSide(color: Colors.grey[100]!)),
                  ),
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _buildMiniStat("Category", report['type']),
                          _buildMiniStat("Visibility", report['visibility']),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(color: badgeBg, borderRadius: BorderRadius.circular(6)),
                            child: Text(
                              statusLabel.toUpperCase(), 
                              style: GoogleFonts.poppins(
                                fontSize: 11, 
                                fontWeight: FontWeight.bold, 
                                color: badgeText,
                              ),
                            ),
                          )
                        ],
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: BouncyBtn(
                              onTap: onEdit,
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                decoration: BoxDecoration(
                                  color: kPrimaryGreen, 
                                  borderRadius: BorderRadius.circular(10),
                                  boxShadow: [BoxShadow(color: kPrimaryGreen.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 3))],
                                ),
                                alignment: Alignment.center,
                                child: Text("Edit", style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                              ),
                            ),
                          ),
                          // Note: Removed redundant export button if handled elsewhere or add functionality here
                        ],
                      )
                    ],
                  ),
                )
              : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniStat(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: GoogleFonts.poppins(fontSize: 10, color: Colors.grey[500], fontWeight: FontWeight.w500)),
        const SizedBox(height: 2),
        Text(value, style: GoogleFonts.poppins(fontSize: 13, color: kDarkBlue, fontWeight: FontWeight.w600)),
      ],
    );
  }
}

// --- ANALYTICS CARD ---
class _AnalyticsCard extends StatefulWidget {
  final Map<int, int> monthlyCounts;
  final Map<String, int> categoryCounts;
  final int totalReports;

  const _AnalyticsCard({
    required this.monthlyCounts,
    required this.categoryCounts,
    required this.totalReports,
  });

  @override
  State<_AnalyticsCard> createState() => _AnalyticsCardState();
}

class _AnalyticsCardState extends State<_AnalyticsCard> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    // Generate data for the last 6 months (simplification: shows fixed months but uses real data if matches)
    final List<Map<String, dynamic>> barData = [
      {'label': 'Jan', 'val': widget.monthlyCounts[1] ?? 0},
      {'label': 'Feb', 'val': widget.monthlyCounts[2] ?? 0},
      {'label': 'Mar', 'val': widget.monthlyCounts[3] ?? 0},
      {'label': 'Apr', 'val': widget.monthlyCounts[4] ?? 0},
      {'label': 'May', 'val': widget.monthlyCounts[5] ?? 0},
      {'label': 'Jun', 'val': widget.monthlyCounts[6] ?? 0},
    ];

    // Find max value to normalize bar height
    int maxVal = 1;
    for (var m in widget.monthlyCounts.values) { if(m > maxVal) maxVal = m; }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.08), 
            blurRadius: 15, 
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Header
          InkWell(
            onTap: () => setState(() => _isExpanded = !_isExpanded),
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: kPrimaryGreen.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                    child: const Icon(Icons.bar_chart_rounded, color: kPrimaryGreen, size: 24),
                  ),
                  const SizedBox(width: 15),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("View Analytics", style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 15, color: kDarkBlue)),
                      Text("Reports insights & trends", style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey)),
                    ],
                  ),
                  const Spacer(),
                  Icon(_isExpanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded, color: Colors.grey),
                ],
              ),
            ),
          ),
          
          // Expanded Content
          AnimatedSize(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
            child: _isExpanded
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Divider(height: 1, color: Color(0xFFF0F0F0)),
                        const SizedBox(height: 24),
                        
                        Text("Reports Created (Current Year)", style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600, color: kDarkBlue)),
                        const SizedBox(height: 20),
                        
                        SizedBox(
                          height: 140,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: barData.map((data) {
                              // Calculate height factor (0.0 to 1.0)
                              double factor = data['val'] / maxVal;
                              // Ensure extremely small values still show a tiny bar
                              if (data['val'] > 0 && factor < 0.1) factor = 0.1;
                              
                              Color barColor = factor > 0.6 ? kPrimaryGreen : (factor > 0.3 ? kCyan : kYellow);
                              
                              return _buildBar(factor, barColor, data['label'], data['val']);
                            }).toList(),
                          ),
                        ),
                        
                        const SizedBox(height: 30),
                        
                        Text("Reports by Category", style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600, color: kDarkBlue)),
                        const SizedBox(height: 16),
                        
                        // Dynamically build category progress rows
                        if (widget.categoryCounts.isEmpty)
                           Text("No data available", style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey)),
                        
                        ...widget.categoryCounts.entries.map((entry) {
                           double progress = entry.value / widget.totalReports;
                           Color color = kPrimaryGreen;
                           if (entry.key.contains('Project')) color = kPrimaryGreen;
                           else if (entry.key.contains('Event')) color = kYellow;
                           else if (entry.key.contains('Progress')) color = kCyan;
                           else color = kOrange;

                           return _buildProgressRow(entry.key, "${entry.value}", progress, color);
                        }),
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  Widget _buildBar(double heightFactor, Color color, String month, int value) {
    return TweenAnimationBuilder<double>(
      duration: const Duration(milliseconds: 600),
      tween: Tween(begin: 0, end: heightFactor),
      builder: (context, val, child) {
        return Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            if (value > 0)
            Text("$value", style: GoogleFonts.poppins(fontSize: 9, color: Colors.grey, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Container(
              width: 12, 
              height: max(4, 100 * val), // Min height 4
              decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(6)),
            ),
            const SizedBox(height: 8),
            Text(month, style: GoogleFonts.poppins(fontSize: 10, color: Colors.grey)),
          ],
        );
      },
    );
  }

  Widget _buildProgressRow(String label, String value, double progress, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Column(
        children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text(label, style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w500, color: Colors.grey[700])),
              Text(value, style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.bold, color: kDarkBlue)),
          ]),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: TweenAnimationBuilder<double>(
              duration: const Duration(milliseconds: 800),
              tween: Tween(begin: 0, end: progress),
              builder: (ctx, val, _) => LinearProgressIndicator(
                value: val, 
                backgroundColor: Colors.grey[100], 
                color: color, 
                minHeight: 6,
              ),
            ),
          )
        ],
      ),
    );
  }
}

// ==========================
//    ANIMATION UTILS
// ==========================

class BouncyBtn extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  const BouncyBtn({super.key, required this.child, required this.onTap});
  @override
  State<BouncyBtn> createState() => _BouncyBtnState();
}
class _BouncyBtnState extends State<BouncyBtn> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  @override
  void initState() {
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 100), lowerBound: 0.0, upperBound: 0.1)..addListener(() { setState(() {}); });
    super.initState();
  }
  @override 
  void dispose() { _controller.dispose(); super.dispose(); }
  
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _controller.forward(),
      onTapUp: (_) { _controller.reverse(); widget.onTap(); },
      onTapCancel: () => _controller.reverse(),
      child: Transform.scale(
        scale: 1 - _controller.value,
        child: widget.child,
      ),
    );
  }
}

class FadeInSlide extends StatelessWidget {
  final Widget child;
  final double delay;
  const FadeInSlide({super.key, required this.child, required this.delay});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeOutQuart, 
      builder: (context, value, child) {
        double delayedValue = (value - (delay * 0.1)).clamp(0.0, 1.0);
        delayedValue = (delayedValue * (1 / (1 - (delay * 0.1)))).clamp(0.0, 1.0);
        
        return Opacity(
          opacity: delayedValue,
          child: Transform.translate(
            offset: Offset(0, 40 * (1 - delayedValue)),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

// 3. CHART PAINTER (DYNAMIC)
class DonutChartPainter extends CustomPainter {
  final int published;
  final int draft;
  final int ongoing;
  final int total;

  DonutChartPainter({
    required this.published,
    required this.draft,
    required this.ongoing,
    required this.total,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final paint = Paint()..style = PaintingStyle.stroke..strokeWidth = 12.0..strokeCap = StrokeCap.round;
    final rect = Rect.fromCircle(center: center, radius: size.width / 2 - 6);
    
    // Ratios
    if (total == 0) {
      paint.color = Colors.grey[200]!;
      canvas.drawArc(rect, 0, 2 * pi, false, paint);
      return;
    }

    double pubRatio = published / total;
    double draftRatio = draft / total;
    double ongoingRatio = ongoing / total;

    // Draw Published (Green)
    paint.color = kPrimaryGreen;
    double startAngle = -pi / 2;
    double sweepAngle = 2 * pi * pubRatio;
    if (pubRatio > 0) canvas.drawArc(rect, startAngle, sweepAngle, false, paint);

    // Draw Draft (Cyan)
    paint.color = kCyan;
    startAngle += sweepAngle;
    sweepAngle = 2 * pi * draftRatio;
    if (draftRatio > 0) canvas.drawArc(rect, startAngle, sweepAngle, false, paint);

    // Draw Ongoing (Orange)
    paint.color = kOrange;
    startAngle += sweepAngle;
    sweepAngle = 2 * pi * ongoingRatio;
    if (ongoingRatio > 0) canvas.drawArc(rect, startAngle, sweepAngle, false, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}