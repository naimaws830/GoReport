import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// --- FIREBASE IMPORTS ---
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// --- IMPORTS ---
import '../../types/report.dart';
import '../../utils/database.dart';
import 'public_saved_reports_screen.dart';
import 'public_profile_screen.dart';
import 'public_preview_report.dart';

// --- THEME COLORS ---
class AppColors {
  static const Color primaryGreen = Color(0xFF67E83D);
  static const Color darkBlue = Color(0xFF1E1E2C);
  static const Color blue = Color(0xFF2962FF);
  static const Color lightBg = Color(0xFFF8F9FD);
  static const Color cardShadow = Color(0x0D000000);
  static const Color greyText = Color(0xFF9E9E9E);
}

class PublicHomeScreen extends StatefulWidget {
  const PublicHomeScreen({super.key});

  @override
  _PublicHomeScreenState createState() => _PublicHomeScreenState();
}

class _PublicHomeScreenState extends State<PublicHomeScreen> {
  int _selectedIndex = 0;

  // Filtering State
  String _searchQuery = '';
  String _selectedCategory = 'All';
  final TextEditingController _searchController = TextEditingController();

  Key _listKey = UniqueKey();

  // Data State
  List<SavedReport> _allReports = [];
  List<String> _categories = ['All'];
  bool _isLoading = true;

  // --- USER & GREETING STATE ---
  String _userName = 'User';
  String _greeting = 'Hello';

  @override
  void initState() {
    super.initState();
    _loadUserData();
    getReports();
  }

  // --- LOGIC: FETCH USER & GREETING ---
  Future<void> _loadUserData() async {
    final hour = DateTime.now().hour;
    String timeGreeting = (hour < 12)
        ? 'Good Morning'
        : (hour < 17)
        ? 'Good Afternoon'
        : 'Good Evening';

    String name = 'User';
    final user = FirebaseAuth.instance.currentUser;

    if (user != null) {
      try {
        DocumentSnapshot userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();

        if (userDoc.exists) {
          final data = userDoc.data() as Map<String, dynamic>;
          name = data['fullName'] ?? data['name'] ?? 'User';
          if (name.contains(' ')) name = name.split(' ')[0];
        }
      } catch (e) {
        debugPrint("Error fetching user name: $e");
      }
    }

    if (mounted) {
      setState(() {
        _greeting = timeGreeting;
        _userName = name;
      });
    }
  }

  // --- LOGIC: FETCH USER'S SAVED IDs ---
  Future<List<String>> _fetchUserSavedIds() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return [];

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('saved_reports')
          .get();

      return snapshot.docs.map((doc) => doc.id).toList();
    } catch (e) {
      debugPrint("Error fetching saved IDs: $e");
      return [];
    }
  }

  // --- LOGIC: FETCH REPORTS & SYNC SAVED STATUS ---
  Future<void> getReports() async {
    try {
      // 1. Fetch All Public Reports
      final querySnapshot = await db.collection("reports").get();
      List<SavedReport> result = querySnapshot.docs
          .map((doc) => SavedReport.fromMap(doc.data(), documentId: doc.id))
          .toList();

      // 2. Fetch User's Saved IDs (Persistence Check)
      final List<String> savedIds = await _fetchUserSavedIds();

      // 3. Sync 'isSaved' status
      for (var report in result) {
        if (savedIds.contains(report.id)) {
          report.isSaved = true;
        } else {
          report.isSaved = false;
        }
      }

      // 4. SORT: Latest to Previous (Descending Date)
      result.sort((a, b) {
        if (b.createdAt == null) return -1;
        if (a.createdAt == null) return 1;
        return b.createdAt!.compareTo(a.createdAt!);
      });

      // 5. EXTRACT CATEGORIES
      Set<String> uniqueCategories = {'All'};
      for (var report in result) {
        if (report.category.isNotEmpty) {
          uniqueCategories.add(report.category);
        }
      }

      if (mounted) {
        setState(() {
          _allReports = result;
          _categories = uniqueCategories.toList();
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("Error fetching reports: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // --- LOGIC: PERSISTENT TOGGLE SAVE ---
  Future<void> _toggleSaveReport(String reportId) async {
    final user = FirebaseAuth.instance.currentUser;
    print(user);
    // 1. Update UI Immediately (Optimistic Update)
    setState(() {
      int index = _allReports.indexWhere((r) => r.id == reportId);
      if (index != -1) {
        _allReports[index].isSaved = !(_allReports[index].isSaved ?? false);
      }
    });

    // 2. Update Firestore Background
    if (user != null) {
      final docRef = db
          .collection('users')
          .doc(user.uid)
          .collection('saved_reports')
          .doc(reportId);

      final report = _allReports.firstWhere((r) => r.id == reportId);
      final isNowSaved = report.isSaved ?? false;

      try {
        if (isNowSaved) {
          // Add to saved_reports subcollection
          print("Saving report to Firestore...");
          await docRef.set({
            'savedAt': FieldValue.serverTimestamp(),
            'reportId': reportId,
          });
        } else {
          // Remove from saved_reports subcollection
          print("Deleting report from Firestore...");
          await docRef.delete();
        }
      } catch (e) {
        debugPrint("Error updating saved status: $e");
        // Optional: Revert UI if DB fails
      }
    }
  }

  void _toggleExpandReport(String reportId) {
    setState(() {
      int index = _allReports.indexWhere((r) => r.id == reportId);
      if (index != -1) {
        _allReports[index].isExpanded =
            !(_allReports[index].isExpanded ?? false);
      }
    });
  }

  // --- LOGIC: FILTERING ---
  List<SavedReport> get _filteredReports {
    List<SavedReport> sourceList = _allReports;
    return sourceList.where((report) {
      bool categoryMatches =
          _selectedCategory == 'All' || report.category == _selectedCategory;
      String search = _searchQuery.toLowerCase();
      bool searchMatches =
          _searchQuery.isEmpty ||
          report.reportTitle.toString().toLowerCase().contains(search) ||
          report.author.toString().toLowerCase().contains(search) ||
          report.status.toString().toLowerCase().contains(search);
      return categoryMatches && searchMatches;
    }).toList();
  }

  SavedReport? get _featuredReport {
    if (_allReports.isEmpty) return null;
    return _allReports.first;
  }

  List<SavedReport> get _displayList {
    List<SavedReport> filtered = _filteredReports;
    if (_searchQuery.isEmpty &&
        _selectedCategory == 'All' &&
        filtered.isNotEmpty) {
      return filtered.sublist(1);
    }
    return filtered;
  }

  int get _savedCount => _allReports.where((r) => r.isSaved == true).length;

  // --- UI BUILD ---

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.lightBg,
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primaryGreen),
            )
          : _buildBody(),
      bottomNavigationBar: _buildBottomNavigation(),
    );
  }

  Widget _buildBody() {
    switch (_selectedIndex) {
      case 0:
        return _buildHomeView();
      case 1:
        final savedItems = _allReports.where((r) => r.isSaved == true).toList();
        return PublicSavedReportsScreen(
          savedReports: savedItems,
          onToggleSave: (id) {
            _toggleSaveReport(id);
            ScaffoldMessenger.of(context).clearSnackBars();
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text("Removed from collection"),
                backgroundColor: AppColors.darkBlue,
                duration: Duration(seconds: 1),
                behavior: SnackBarBehavior.floating,
              ),
            );
          },
        );
      case 2:
        return const PublicProfileScreen();
      default:
        return _buildHomeView();
    }
  }

  Widget _buildHomeView() {
    final displayList = _displayList;
    final topReport = _featuredReport;

    return RefreshIndicator(
      onRefresh: () async {
        _loadUserData();
        await getReports();
        setState(() => _listKey = UniqueKey());
      },
      color: AppColors.primaryGreen,
      child: SafeArea(
        child: CustomScrollView(
          key: _listKey,
          slivers: [
            // 1. Sticky Header
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _WelcomeHeader(greeting: _greeting, userName: _userName),
                    const SizedBox(height: 20),
                    _SearchBar(
                      controller: _searchController,
                      onChanged: (val) => setState(() => _searchQuery = val),
                      onClear: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                    ),
                  ],
                ),
              ),
            ),

            // 2. Dynamic Categories
            SliverToBoxAdapter(
              child: SizedBox(
                height: 50,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  scrollDirection: Axis.horizontal,
                  itemCount: _categories.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final cat = _categories[index];
                    final isSelected = _selectedCategory == cat;
                    return ChoiceChip(
                      label: Text(cat),
                      selected: isSelected,
                      onSelected: (bool selected) {
                        setState(() {
                          _selectedCategory = cat;
                        });
                      },
                      selectedColor: AppColors.primaryGreen,
                      backgroundColor: Colors.white,
                      labelStyle: GoogleFonts.poppins(
                        color: isSelected
                            ? AppColors.darkBlue
                            : Colors.grey[600],
                        fontWeight: isSelected
                            ? FontWeight.w600
                            : FontWeight.w500,
                      ),
                      side: BorderSide(
                        color: isSelected
                            ? Colors.transparent
                            : Colors.grey[200]!,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      showCheckmark: false,
                    );
                  },
                ),
              ),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 20)),

            // 3. Featured Section
            if (_searchQuery.isEmpty &&
                _selectedCategory == 'All' &&
                topReport != null)
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Featured Report',
                            style: GoogleFonts.poppins(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: AppColors.darkBlue,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.red[50],
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: Text(
                              "NEW",
                              style: GoogleFonts.poppins(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: Colors.red,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  PublicPreviewReportScreen(report: topReport),
                            ),
                          );
                        },
                        child: _FeaturedReportCard(report: topReport),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),

            // 4. Results Header
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 10,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _selectedCategory == 'All'
                          ? 'Recent Updates'
                          : '$_selectedCategory Reports',
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: AppColors.darkBlue,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.grey[200],
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${displayList.length} found',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // 5. Main List
            displayList.isEmpty
                ? const SliverToBoxAdapter(
                    child: Center(
                      child: Padding(
                        padding: EdgeInsets.all(50),
                        child: Text("No reports match your filters"),
                      ),
                    ),
                  )
                : SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final report = displayList[index];
                        return _ReportCard(
                          report: report,
                          onToggleSave: () {
                            print(report.id);
                            _toggleSaveReport(report.id); // Triggers DB Update
                            bool isSaved = report.isSaved;
                            ScaffoldMessenger.of(context).clearSnackBars();
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  isSaved
                                      ? "Saved to collection"
                                      : "Removed from collection",
                                ),
                                backgroundColor: AppColors.darkBlue,
                                duration: const Duration(seconds: 1),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          },
                          onToggleExpand: () => _toggleExpandReport(report.id),
                        );
                      }, childCount: displayList.length),
                    ),
                  ),

            // Bottom Padding
            const SliverToBoxAdapter(child: SizedBox(height: 30)),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomNavigation() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) => setState(() => _selectedIndex = index),
        selectedItemColor: AppColors.primaryGreen,
        unselectedItemColor: Colors.grey[400],
        type: BottomNavigationBarType.fixed,
        showUnselectedLabels: true,
        selectedLabelStyle: GoogleFonts.poppins(
          fontWeight: FontWeight.w600,
          fontSize: 11,
        ),
        unselectedLabelStyle: GoogleFonts.poppins(
          fontWeight: FontWeight.w400,
          fontSize: 11,
        ),
        items: [
          const BottomNavigationBarItem(
            icon: Icon(Icons.dashboard_outlined),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Badge(
              isLabelVisible: _savedCount > 0,
              backgroundColor: AppColors.primaryGreen,
              label: Text(
                '$_savedCount',
                style: const TextStyle(
                  color: AppColors.darkBlue,
                  fontWeight: FontWeight.bold,
                  fontSize: 10,
                ),
              ),
              child: const Icon(Icons.bookmark_outline),
            ),
            label: 'Saved',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

// --- WIDGETS ---

class _FeaturedReportCard extends StatelessWidget {
  final SavedReport report;
  const _FeaturedReportCard({required this.report});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      height: 200,
      decoration: BoxDecoration(
        color: AppColors.darkBlue,
        borderRadius: BorderRadius.circular(20),
        image: DecorationImage(
          image: const NetworkImage(
            "https://www.transparenttextures.com/patterns/cubes.png",
          ),
          colorFilter: ColorFilter.mode(
            Colors.black.withOpacity(0.05),
            BlendMode.dstATop,
          ),
          fit: BoxFit.cover,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.darkBlue.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  report.category.toUpperCase(),
                  style: GoogleFonts.poppins(
                    color: AppColors.primaryGreen,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Icon(Icons.star, color: Colors.yellow[700], size: 20),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                report.reportTitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                report.summary ?? "Tap to read more details about this report.",
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(color: Colors.white70, fontSize: 12),
              ),
            ],
          ),
          Row(
            children: [
              Text(
                "Read Now",
                style: GoogleFonts.poppins(
                  color: AppColors.primaryGreen,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 5),
              const Icon(
                Icons.arrow_forward,
                color: AppColors.primaryGreen,
                size: 16,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ReportCard extends StatelessWidget {
  final SavedReport report;
  final VoidCallback onToggleSave;
  final VoidCallback onToggleExpand;

  const _ReportCard({
    required this.report,
    required this.onToggleSave,
    required this.onToggleExpand,
  });

  @override
  Widget build(BuildContext context) {
    final isExpanded = report.isExpanded ?? false;
    final isSaved = report.isSaved ?? false;
    final status = report.status;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: isExpanded
                ? AppColors.primaryGreen.withOpacity(0.1)
                : Colors.black.withOpacity(0.03),
            blurRadius: isExpanded ? 20 : 10,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(
          color: isExpanded ? AppColors.primaryGreen : Colors.transparent,
          width: 1.5,
        ),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: onToggleExpand,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: _getTypeColor(report.category).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      _getTypeIcon(report.category),
                      color: _getTypeColor(report.category),
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            _StatusBadge(status: status),
                            const Spacer(),
                            Text(
                              _formatDate(report.createdAt),
                              style: GoogleFonts.poppins(
                                fontSize: 11,
                                color: Colors.grey[400],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          report.reportTitle,
                          style: GoogleFonts.poppins(
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                            color: AppColors.darkBlue,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${report.author} • ${report.category}',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: Colors.grey[500],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    children: [
                      InkWell(
                        onTap: onToggleSave,
                        child: Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Icon(
                            isSaved ? Icons.bookmark : Icons.bookmark_border,
                            color: isSaved
                                ? AppColors.primaryGreen
                                : Colors.grey[400],
                            size: 22,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          AnimatedCrossFade(
            firstChild: const SizedBox.shrink(),
            secondChild: Column(
              children: [
                Divider(height: 1, color: Colors.grey[100]),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        report.summary ?? "No description",
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          color: Colors.grey[600],
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _StatIcon(
                            Icons.download_rounded,
                            "${report.downloads} DLs",
                          ),
                          _StatIcon(
                            Icons.visibility_outlined,
                            report.visibility,
                          ),
                          SizedBox(
                            height: 36,
                            child: ElevatedButton(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        PublicPreviewReportScreen(
                                          report: report,
                                        ),
                                  ),
                                );
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.darkBlue,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              child: Text(
                                "View",
                                style: GoogleFonts.poppins(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            crossFadeState: isExpanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 250),
          ),
        ],
      ),
    );
  }

  String _formatDate(dynamic date) {
    if (date == null) return '';
    if (date is String) return date.split(' ')[0];
    return date.toString();
  }

  Color _getTypeColor(String type) {
    switch (type) {
      case 'Financial':
        return Colors.green;
      case 'Event':
        return Colors.purple;
      case 'Technical':
        return Colors.orange;
      case 'HR':
        return Colors.pink;
      default:
        return AppColors.blue;
    }
  }

  IconData _getTypeIcon(String type) {
    switch (type) {
      case 'Financial':
        return Icons.attach_money;
      case 'Event':
        return Icons.event;
      case 'Technical':
        return Icons.terminal;
      case 'HR':
        return Icons.people_outline;
      default:
        return Icons.folder_open;
    }
  }
}

class _StatusBadge extends StatelessWidget {
  final String status;
  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    Color color;
    switch (status) {
      case 'Published':
        color = Colors.green;
        break;
      case 'Ongoing':
      case 'Progress':
        color = AppColors.blue;
        break;
      case 'Draft':
        color = Colors.orange;
        break;
      default:
        color = Colors.grey;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        status.toUpperCase(),
        style: GoogleFonts.poppins(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class _StatIcon extends StatelessWidget {
  final IconData icon;
  final String text;
  const _StatIcon(this.icon, this.text);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.grey[400]),
        const SizedBox(width: 6),
        Text(
          text,
          style: GoogleFonts.poppins(
            fontSize: 12,
            color: Colors.grey[600],
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _WelcomeHeader extends StatelessWidget {
  final String greeting;
  final String userName;

  const _WelcomeHeader({required this.greeting, required this.userName});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$greeting, $userName',
              style: GoogleFonts.poppins(fontSize: 16, color: Colors.grey[600]),
            ),
            Text(
              'Discover Reports',
              style: GoogleFonts.poppins(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: AppColors.darkBlue,
              ),
            ),
          ],
        ),
        CircleAvatar(
          backgroundColor: Colors.grey[200],
          radius: 24,
          child: const Icon(
            Icons.notifications_outlined,
            color: AppColors.darkBlue,
          ),
        ),
      ],
    );
  }
}

class _SearchBar extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  const _SearchBar({
    required this.controller,
    required this.onChanged,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        decoration: InputDecoration(
          hintText: 'Search title, type or author...',
          hintStyle: GoogleFonts.poppins(color: Colors.grey[400], fontSize: 14),
          prefixIcon: Icon(Icons.search, color: Colors.grey[400]),
          suffixIcon: controller.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear, size: 18),
                  color: Colors.grey[400],
                  onPressed: onClear,
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
        ),
      ),
    );
  }
}
