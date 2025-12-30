import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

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
  String _selectedCategory = 'All'; // New: Category Filter
  final TextEditingController _searchController = TextEditingController();
  
  Key _listKey = UniqueKey();

  late List<SavedReport> _allReports = [];

  Future<void> getReports() async {
    final querySnapshot = await db.collection("reports").get();

    final result = querySnapshot.docs
        .map((doc) => SavedReport.fromMap(doc.data()))
        .toList();

    setState(() {
      _allReports = result;
    });
  }

  @override
  void initState() {
    super.initState();
    getReports();
  }
  // --- EXPANDED DUMMY DATA (Scalability Test) ---
  // final List<Map<String, dynamic>> _allReports = [
  //   {
  //     "id": "1",
  //     "title": "Mobile App UI/UX Overhaul",
  //     "type": "Project",
  //     "status": "Published",
  //     "created": "2025-05-12",
  //     "downloads": 120,
  //     "visibility": "Public",
  //     "author": "Raynold K",
  //     "description": "Complete redesign documentation including wireframes and high-fidelity prototypes.",
  //     "isSaved": true,
  //     "isExpanded": false,
  //     "isFeatured": true, // New field for highlighted cards
  //   },
  //   {
  //     "id": "2",
  //     "title": "Q2 Financial Statement",
  //     "type": "Financial",
  //     "status": "Published",
  //     "created": "2025-05-10",
  //     "downloads": 85,
  //     "visibility": "Public",
  //     "author": "Finance Dept",
  //     "description": "Quarterly financial breakdown and budget allocation for Q3.",
  //     "isSaved": false,
  //     "isExpanded": false,
  //   },
  //   {
  //     "id": "3",
  //     "title": "Community Outreach Event",
  //     "type": "Event",
  //     "status": "Draft",
  //     "created": "2025-05-08",
  //     "downloads": 0,
  //     "visibility": "Private",
  //     "author": "Sarah J",
  //     "description": "Planning draft for the upcoming charity run in Kuching.",
  //     "isSaved": false,
  //     "isExpanded": false,
  //   },
  //   {
  //     "id": "4",
  //     "title": "Server Migration Log",
  //     "type": "Technical",
  //     "status": "Ongoing",
  //     "created": "2025-05-05",
  //     "downloads": 12,
  //     "visibility": "Internal",
  //     "author": "DevOps Team",
  //     "description": "Live log of the AWS migration process.",
  //     "isSaved": true,
  //     "isExpanded": false,
  //   },
  //   {
  //     "id": "5",
  //     "title": "Annual Board Meeting Minutes",
  //     "type": "Meeting",
  //     "status": "Published",
  //     "created": "2025-04-20",
  //     "downloads": 45,
  //     "visibility": "Public",
  //     "author": "Secretary",
  //     "description": "Official minutes from the annual general meeting held at HQ.",
  //     "isSaved": false,
  //     "isExpanded": false,
  //   },
  //   {
  //     "id": "6",
  //     "title": "Marketing Campaign 2025",
  //     "type": "Project",
  //     "status": "Progress",
  //     "created": "2025-04-15",
  //     "downloads": 30,
  //     "visibility": "Public",
  //     "author": "Marketing",
  //     "description": "Strategy for social media rollout and influencer partnerships.",
  //     "isSaved": false,
  //     "isExpanded": false,
  //   },
  //   {
  //     "id": "7",
  //     "title": "Safety Inspection Report",
  //     "type": "Visit",
  //     "status": "Published",
  //     "created": "2025-03-10",
  //     "downloads": 15,
  //     "visibility": "Public",
  //     "author": "Safety Officer",
  //     "description": "Site visit report regarding fire safety compliance.",
  //     "isSaved": false,
  //     "isExpanded": false,
  //   },
  //   {
  //     "id": "8",
  //     "title": "Internship Program Review",
  //     "type": "HR",
  //     "status": "Draft",
  //     "created": "2025-02-28",
  //     "downloads": 5,
  //     "visibility": "Internal",
  //     "author": "HR Manager",
  //     "description": "Performance review of the Spring 2025 intern batch.",
  //     "isSaved": false,
  //     "isExpanded": false,
  //   },
  //   {
  //     "id": "9",
  //     "title": "Sustainability Initiative",
  //     "type": "Project",
  //     "status": "Ongoing",
  //     "created": "2025-05-11",
  //     "downloads": 22,
  //     "visibility": "Public",
  //     "author": "Green Team",
  //     "description": "Progress on solar panel installation.",
  //     "isSaved": true,
  //     "isExpanded": false,
  //   },
  // ];

  // Categories for the Filter Chips
  final List<String> _categories = [
    'All',
    'Project',
    'Financial',
    'Event',
    'Technical',
    'Meeting',
    'Visit'
  ];

  // --- LOGIC ---

  List<SavedReport> get _filteredReports {
    return _allReports.where((report) {
      // 1. Check Category
      bool categoryMatches = _selectedCategory == 'All' || 
                             report.category == _selectedCategory;
      
      // 2. Check Search Text
      String search = _searchQuery.toLowerCase();
      bool searchMatches = _searchQuery.isEmpty ||
          report.projectTitle.toString().toLowerCase().contains(search) ||
          report.author.toString().toLowerCase().contains(search) ||
          report.status.toString().toLowerCase().contains(search);

      return categoryMatches && searchMatches;
    }).toList();
  }

  int get _savedCount => _allReports.where((r) => r.isSaved == true).length;

  void _toggleSaveReport(String reportId) {
    setState(() {
      int index = _allReports.indexWhere((r) => r.id == reportId);
      if (index != -1) {
        _allReports[index].isSaved = !(_allReports[index].isSaved ?? false);
      }
    });
  }

  void _toggleExpandReport(String reportId) {
    setState(() {
      int index = _allReports.indexWhere((r) => r.id == reportId);
      if (index != -1) {
        _allReports[index].isExpanded = !(_allReports[index].isExpanded ?? false);
      }
    });
  }

  // --- UI BUILD ---

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.lightBg,
      body: _buildBody(),
      bottomNavigationBar: _buildBottomNavigation(),
    );
  }

  Widget _buildBody() {
    switch (_selectedIndex) {
      case 0:
        return _buildHomeView();
      case 1:
        // Pass filtered saved list to Saved Screen
        final savedItems = _allReports.where((r) => r.isSaved == true).toList();
        return PublicSavedReportsScreen(
          savedReports: savedItems, 
          onToggleSave: (id) {
            _toggleSaveReport(id);
            // Show snackbar feedback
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
    return RefreshIndicator(
      onRefresh: () async {
        await Future.delayed(const Duration(seconds: 1));
        setState(() => _listKey = UniqueKey());
      },
      color: AppColors.primaryGreen,
      child: SafeArea(
        child: CustomScrollView( // Changed to CustomScrollView for better scrolling performance
          key: _listKey,
          slivers: [
            // 1. Sticky Header
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _WelcomeHeader(),
                    const SizedBox(height: 20),
                    _SearchBar(
                      controller: _searchController, 
                      onChanged: (val) => setState(() => _searchQuery = val),
                      onClear: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      }
                    ),
                  ],
                ),
              ),
            ),

            // 2. Horizontal Category Filter (Sticky-ish feel)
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
                        color: isSelected ? AppColors.darkBlue : Colors.grey[600],
                        fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                      ),
                      side: BorderSide(color: isSelected ? Colors.transparent : Colors.grey[200]!),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      showCheckmark: false,
                    );
                  },
                ),
              ),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 20)),

            // 3. Featured Section (Only show if no search/filter active)
            if (_searchQuery.isEmpty && _selectedCategory == 'All')
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Text(
                        'Featured Report',
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: AppColors.darkBlue,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 190,
                      child: PageView.builder(
                        controller: PageController(viewportFraction: 0.9),
                        itemCount: _allReports.where((r) => r.isFeatured == true).length,
                        itemBuilder: (context, index) {
                          final featured = _allReports.where((r) => r.isFeatured == true).toList()[index];
                          return Padding(
                            padding: const EdgeInsets.only(right: 10),
                            child: _FeaturedReportCard(report: featured),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),

            // 4. Results Header
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _selectedCategory == 'All' ? 'Recent Updates' : '$_selectedCategory Reports',
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: AppColors.darkBlue,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.grey[200],
                        borderRadius: BorderRadius.circular(8)
                      ),
                      child: Text(
                        '${_filteredReports.length} found',
                        style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[600]),
                      ),
                    )
                  ],
                ),
              ),
            ),

            // 5. Main List
            _filteredReports.isEmpty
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
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final report = _filteredReports[index];
                          return _ReportCard(
                            report: report,
                            onToggleSave: () {
                              _toggleSaveReport(report.id);
                              bool isSaved = report.isSaved;
                              ScaffoldMessenger.of(context).clearSnackBars();
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(isSaved ? "Saved to collection" : "Removed from collection"),
                                  backgroundColor: AppColors.darkBlue,
                                  duration: const Duration(seconds: 1),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            },
                            onToggleExpand: () => _toggleExpandReport(report.id),
                          );
                        },
                        childCount: _filteredReports.length,
                      ),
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
            color: Colors.black.withValues(alpha: 0.05),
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
        selectedLabelStyle: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 11),
        unselectedLabelStyle: GoogleFonts.poppins(fontWeight: FontWeight.w400, fontSize: 11),
        items: [
          const BottomNavigationBarItem(icon: Icon(Icons.dashboard_outlined), label: 'Home'),
          BottomNavigationBarItem(
              icon: Badge(
                isLabelVisible: _savedCount > 0,
                backgroundColor: AppColors.primaryGreen,
                label: Text(
                  '$_savedCount',
                  style: const TextStyle(color: AppColors.darkBlue, fontWeight: FontWeight.bold, fontSize: 10),
                ),
                child: const Icon(Icons.bookmark_outline),
              ),
              label: 'Saved'),
          const BottomNavigationBarItem(icon: Icon(Icons.person_outline), label: 'Profile'),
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
      decoration: BoxDecoration(
        color: AppColors.darkBlue,
        borderRadius: BorderRadius.circular(20),
        image: DecorationImage(
          image: const NetworkImage("https://www.transparenttextures.com/patterns/cubes.png"), // Subtle pattern
          colorFilter: ColorFilter.mode(Colors.black.withOpacity(0.05), BlendMode.dstATop),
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
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  "FEATURED",
                  style: GoogleFonts.poppins(color: AppColors.primaryGreen, fontSize: 10, fontWeight: FontWeight.bold),
                ),
              ),
              Icon(Icons.star, color: Colors.yellow[700], size: 20),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                report.projectTitle,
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
                report.summary,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(
                  color: Colors.white70,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          Row(
            children: [
              Text(
                "Read Now",
                style: GoogleFonts.poppins(color: AppColors.primaryGreen, fontWeight: FontWeight.w600),
              ),
              const SizedBox(width: 5),
              const Icon(Icons.arrow_forward, color: AppColors.primaryGreen, size: 16),
            ],
          )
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
    required this.onToggleExpand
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
            color: isExpanded ? AppColors.primaryGreen.withOpacity(0.1) : Colors.black.withOpacity(0.03),
            blurRadius: isExpanded ? 20 : 10,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(
          color: isExpanded ? AppColors.primaryGreen : Colors.transparent,
          width: 1.5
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
                  // Icon box based on type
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
                  // Content
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            _StatusBadge(status: status),
                            const Spacer(),
                            Text(
                              report.createdAt.toString(),
                              style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey[400]),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          report.projectTitle,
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
                  // Actions
                  Column(
                    children: [
                      InkWell(
                        onTap: onToggleSave,
                        child: Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Icon(
                            isSaved ? Icons.bookmark : Icons.bookmark_border,
                            color: isSaved ? AppColors.primaryGreen : Colors.grey[400],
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
          
          // Expanded Details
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
                        style: GoogleFonts.poppins(fontSize: 13, color: Colors.grey[600], height: 1.5),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _StatIcon(Icons.download_rounded, "${report.downloads} DLs"),
                          _StatIcon(Icons.visibility_outlined, report.visibility),
                          SizedBox(
                            height: 36,
                            child: ElevatedButton(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (context) => PublicPreviewReportScreen(report: report)),
                                );
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.darkBlue,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                              child: Text("View", style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600)),
                            ),
                          )
                        ],
                      )
                    ],
                  ),
                ),
              ],
            ),
            crossFadeState: isExpanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 250),
          ),
        ],
      ),
    );
  }

  Color _getTypeColor(String type) {
    switch (type) {
      case 'Financial': return Colors.green;
      case 'Event': return Colors.purple;
      case 'Technical': return Colors.orange;
      case 'HR': return Colors.pink;
      default: return AppColors.blue;
    }
  }

  IconData _getTypeIcon(String type) {
    switch (type) {
      case 'Financial': return Icons.attach_money;
      case 'Event': return Icons.event;
      case 'Technical': return Icons.terminal;
      case 'HR': return Icons.people_outline;
      default: return Icons.folder_open;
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
      case 'Published': color = Colors.green; break;
      case 'Ongoing':
      case 'Progress': color = AppColors.blue; break;
      case 'Draft': color = Colors.orange; break;
      default: color = Colors.grey;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        status.toUpperCase(),
        style: GoogleFonts.poppins(fontSize: 10, fontWeight: FontWeight.w700, color: color),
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
        Text(text, style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[600], fontWeight: FontWeight.w500)),
      ],
    );
  }
}

class _WelcomeHeader extends StatelessWidget {
  const _WelcomeHeader();
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Hello, Raynold', style: GoogleFonts.poppins(fontSize: 16, color: Colors.grey[600])),
            Text('Discover Reports', style: GoogleFonts.poppins(fontSize: 26, fontWeight: FontWeight.bold, color: AppColors.darkBlue)),
          ],
        ),
        CircleAvatar(
          backgroundColor: Colors.grey[200],
          radius: 24,
          child: const Icon(Icons.notifications_outlined, color: AppColors.darkBlue),
        )
      ],
    );
  }
}

class _SearchBar extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  const _SearchBar({required this.controller, required this.onChanged, required this.onClear});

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
              ? IconButton(icon: const Icon(Icons.clear, size: 18), color: Colors.grey[400], onPressed: onClear)
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
      ),
    );
  }
}