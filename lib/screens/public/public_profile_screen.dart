import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import 'package:intl/intl.dart';

// --- FIREBASE IMPORTS ---
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// --- NAV IMPORTS ---
import '../auth/login_screen.dart';

// --- COLORS ---
const Color primaryGreen = Color(0xFF67E83D);
const Color kDarkBlue = Color(0xFF1E1E2C);
const Color kRedLogout = Color(0xFFFF5252);
const Color kLightBg = Color(0xFFF8F9FD);
const Color kWhite = Colors.white;

class PublicProfileScreen extends StatefulWidget {
  const PublicProfileScreen({super.key});

  @override
  State<PublicProfileScreen> createState() => _PublicProfileScreenState();
}

class _PublicProfileScreenState extends State<PublicProfileScreen> {
  // --- STATE VARIABLES ---
  String _name = 'Loading...';
  String _email = 'Loading...';
  File? _profileImage;
  String _selectedTimeRange = 'All Time';
  bool _isLoadingStats = true; 

  // Stats State
  int _statTotalReports = 0;
  int _statSaved = 0; // Will remain 0 as we are fetching reports only
  int _statDownloads = 0;
  int _statPublic = 0;
 
  final ImagePicker _picker = ImagePicker();
  final User? currentUser = FirebaseAuth.instance.currentUser;

  @override
  void initState() {
    super.initState();
    _loadProfileData();
    _fetchRealStats(); // Fetch live report data
  }

  // --- LOGIC: FETCH REPORT DATA ONLY ---
  Future<void> _fetchRealStats() async {
    if (currentUser == null) return;

    setState(() => _isLoadingStats = true);

    try {
      final String uid = currentUser!.uid;
      final DateTime now = DateTime.now();

      // 1. Fetch User's Own Reports (Created by User)
      // We strictly fetch from 'reports' collection only.
      QuerySnapshot myReportsSnapshot = await FirebaseFirestore.instance
          .collection('reports')
          .where('authorId', isEqualTo: uid)
          .get();

      int total = 0;
      int public = 0;
      int downloads = 0;

      for (var doc in myReportsSnapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        
        // Parse 'created' date from the report data
        DateTime? dateToCheck = _parseDate(data['created']);

        // Check if this report falls within the selected time range
        if (_isDateInSelectedRange(dateToCheck, now)) {
          total++;
          downloads += (data['downloads'] as num? ?? 0).toInt();
          if (data['visibility'] == 'Public') {
            public++;
          }
        }
      }

      // NOTE: We are NOT fetching 'saved_reports' here as per "fetch data of report only".
      
      if (mounted) {
        setState(() {
          _statTotalReports = total;
          _statDownloads = downloads;
          _statPublic = public;
          _isLoadingStats = false;
        });
      }

    } catch (e) {
      debugPrint("Error fetching stats: $e");
      if (mounted) setState(() => _isLoadingStats = false);
    }
  }

  // Helper: Date Parser (Handles Timestamp or String)
  DateTime? _parseDate(dynamic dateField) {
    if (dateField == null) return null;
    if (dateField is Timestamp) {
      return dateField.toDate();
    } else if (dateField is String) {
      try { return DateTime.parse(dateField); } catch (_) { return null; }
    }
    return null;
  }

  // Helper: Date Range Logic
  bool _isDateInSelectedRange(DateTime? date, DateTime now) {
    if (_selectedTimeRange == 'All Time') return true;
    if (date == null) return false; 

    if (_selectedTimeRange == 'This Month') {
      return date.year == now.year && date.month == now.month;
    } else if (_selectedTimeRange == 'This Year') {
      return date.year == now.year;
    }
    return true;
  }

  // --- LOGIC: LOAD PROFILE DATA ---
  Future<void> _loadProfileData() async {
    final prefs = await SharedPreferences.getInstance();
    String? imagePath = prefs.getString('userImagePath');
    if (imagePath != null && File(imagePath).existsSync()) {
      setState(() {
        _profileImage = File(imagePath);
      });
    }

    if (currentUser != null) {
      try {
        DocumentSnapshot userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(currentUser!.uid)
            .get();

        if (userDoc.exists) {
          Map<String, dynamic> data = userDoc.data() as Map<String, dynamic>;
          setState(() {
            _name = data['fullName'] ?? data['name'] ?? 'User';
            _email = data['email'] ?? currentUser!.email ?? 'No Email';
          });
        }
      } catch (e) {
        debugPrint("Error fetching Firebase data: $e");
      }
    }
  }

  Future<void> _saveProfileText(String newName, String newEmail) async {
    if (currentUser != null) {
      try {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(currentUser!.uid)
            .update({
          'fullName': newName,
          'email': newEmail,  
        });
       
        if (mounted) _showSnackBar('Profile updated!', primaryGreen);
      } catch (e) {
        _showSnackBar('Failed to save online', Colors.red);
      }
    }
  }

  Future<void> _pickImage() async {
    try {
      final XFile? pickedFile = await _picker.pickImage(source: ImageSource.gallery);
      if (pickedFile != null) {
        final directory = await getApplicationDocumentsDirectory();
        final String fileName = 'profile_${DateTime.now().millisecondsSinceEpoch}.jpg';
        final String newPath = path.join(directory.path, fileName);
        final File localImage = await File(pickedFile.path).copy(newPath);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('userImagePath', newPath);

        setState(() {
          _profileImage = localImage;
        });
        if (mounted) _showSnackBar('Profile picture updated!', primaryGreen);
      }
    } catch (e) {
      _showSnackBar('Failed to update image', Colors.red);
    }
  }

  // --- FEATURE: CHANGE PASSWORD ---
  void _showChangePasswordDialog() {
    final currentPassController = TextEditingController();
    final newPassController = TextEditingController();
    final confirmPassController = TextEditingController();
   
    bool isLoading = false;
    bool isObscureCurrent = true;
    bool isObscureNew = true;
    bool isObscureConfirm = true;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return Dialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            backgroundColor: Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: Colors.blue[50], shape: BoxShape.circle),
                    child: const Icon(Icons.lock_clock_outlined, color: kDarkBlue, size: 32),
                  ),
                  const SizedBox(height: 20),
                  Text("Change Password", style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.bold, color: kDarkBlue)),
                  const SizedBox(height: 20),

                  _buildDialogTextField(
                    controller: currentPassController,
                    hint: "Current Password",
                    isObscure: isObscureCurrent,
                    onToggle: () => setDialogState(() => isObscureCurrent = !isObscureCurrent)
                  ),
                  const SizedBox(height: 12),

                  _buildDialogTextField(
                    controller: newPassController,
                    hint: "New Password",
                    isObscure: isObscureNew,
                    onToggle: () => setDialogState(() => isObscureNew = !isObscureNew)
                  ),
                  const SizedBox(height: 12),

                  _buildDialogTextField(
                    controller: confirmPassController,
                    hint: "Confirm New Password",
                    isObscure: isObscureConfirm,
                    onToggle: () => setDialogState(() => isObscureConfirm = !isObscureConfirm)
                  ),
                 
                  const SizedBox(height: 24),
                 
                  Row(
                    children: [
                      Expanded(
                        child: TextButton(
                          onPressed: isLoading ? null : () => Navigator.pop(context),
                          child: Text("Cancel", style: GoogleFonts.poppins(color: Colors.grey[600], fontWeight: FontWeight.w600)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: isLoading ? null : () async {
                            if (newPassController.text != confirmPassController.text) {
                              _showSnackBar("New passwords do not match", Colors.red);
                              return;
                            }
                            if (newPassController.text.length < 6) {
                              _showSnackBar("Password must be at least 6 characters", Colors.red);
                              return;
                            }
                            if (currentPassController.text.isEmpty) {
                              _showSnackBar("Please enter your current password", Colors.red);
                              return;
                            }

                            setDialogState(() => isLoading = true);

                            try {
                              User? user = FirebaseAuth.instance.currentUser;
                              if (user != null && user.email != null) {
                                AuthCredential credential = EmailAuthProvider.credential(
                                  email: user.email!,
                                  password: currentPassController.text,
                                );
                                await user.reauthenticateWithCredential(credential);
                                await user.updatePassword(newPassController.text);

                                if (mounted) {
                                  Navigator.pop(context);
                                  _showSnackBar("Password updated successfully!", primaryGreen);
                                }
                              } else {
                                _showSnackBar("Error: No active user found", Colors.red);
                              }
                            } on FirebaseAuthException catch (e) {
                              String err = "Update failed";
                              if (e.code == 'wrong-password') err = "Current password is incorrect";
                              if (e.code == 'weak-password') err = "New password is too weak";
                              _showSnackBar(err, Colors.red);
                            } catch (e) {
                              _showSnackBar("An error occurred. Please try again.", Colors.red);
                            } finally {
                              if (mounted) setDialogState(() => isLoading = false);
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: kDarkBlue,
                            elevation: 0,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: isLoading
                            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                            : Text("Update", style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600)),
                        ),
                      ),
                    ],
                  )
                ],
              ),
            ),
          );
        }
      ),
    );
  }

  Widget _buildDialogTextField({required TextEditingController controller, required String hint, required bool isObscure, required VoidCallback onToggle}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(12),
      ),
      child: TextField(
        controller: controller,
        obscureText: isObscure,
        style: GoogleFonts.poppins(color: kDarkBlue),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: GoogleFonts.poppins(color: Colors.grey[400], fontSize: 13),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          suffixIcon: IconButton(
            icon: Icon(isObscure ? Icons.visibility_off_rounded : Icons.visibility_rounded, color: Colors.grey[400], size: 20),
            onPressed: onToggle,
          ),
        ),
      ),
    );
  }

  // --- LOGOUT DIALOG ---
  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: Colors.white,
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: kRedLogout.withOpacity(0.1), shape: BoxShape.circle),
                child: const Icon(Icons.logout, color: kRedLogout, size: 32)
              ),
              const SizedBox(height: 20),
              Text('Log Out', style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.bold, color: kDarkBlue)),
              const SizedBox(height: 8),
              Text('Are you sure you want to log out?', textAlign: TextAlign.center, style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey)),
              const SizedBox(height: 30),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text('Cancel', style: GoogleFonts.poppins(color: Colors.grey[600], fontWeight: FontWeight.w600))
                    )
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () async {
                        await FirebaseAuth.instance.signOut();
                        if (mounted) {
                          Navigator.pushAndRemoveUntil(
                            context,
                            MaterialPageRoute(builder: (context) => const LoginScreen()),
                            (route) => false,
                          );
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: kRedLogout,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))
                      ),
                      child: Text('Log Out', style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600))
                    )
                  ),
                ],
              )
            ],
          ),
        ),
      ),
    );
  }

  // --- HELPER SHEETS ---
  void _showEditProfileSheet() {
    final nameController = TextEditingController(text: _name);
    final emailController = TextEditingController(text: _email);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (BuildContext context, StateSetter setModalState) {
          return Container(
            padding: EdgeInsets.only(
              left: 24, right: 24, top: 24,
              bottom: MediaQuery.of(context).viewInsets.bottom + 24
            ),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(30))
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(10)))),
                const SizedBox(height: 20),
                Text("Edit Profile", style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.bold, color: kDarkBlue)),
                const SizedBox(height: 20),
               
                Center(
                  child: Stack(
                    children: [
                      CircleAvatar(
                        radius: 40,
                        backgroundColor: Colors.grey[200],
                        backgroundImage: _profileImage != null
                            ? FileImage(_profileImage!) as ImageProvider
                            : null,
                        child: _profileImage == null ? const Icon(Icons.person, size: 40, color: Colors.grey) : null,
                      ),
                      Positioned(
                        bottom: 0, right: 0,
                        child: GestureDetector(
                          onTap: () async {
                             await _pickImage();
                             setModalState(() {});
                          },
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: const BoxDecoration(color: primaryGreen, shape: BoxShape.circle),
                            child: const Icon(Icons.camera_alt, size: 14, color: kDarkBlue),
                          ),
                        ),
                      )
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                _buildTextField("Full Name", nameController, Icons.person_outline),
                const SizedBox(height: 16),
                _buildTextField("Email Address", emailController, Icons.email_outlined),
               
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton(
                    onPressed: () async {
                      setState(() {
                        _name = nameController.text;
                        _email = emailController.text;
                      });
                     
                      await _saveProfileText(nameController.text, emailController.text);
                      _fetchRealStats(); // Refresh stats
                     
                      if (mounted) Navigator.pop(context);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: kDarkBlue,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: Text("Save Changes", style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                  ),
                )
              ],
            ),
          );
        }
      ),
    );
  }

  void _showHelpCenterSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.75,
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
        child: Column(
          children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(10)))),
            const SizedBox(height: 20),
            Text("Help Center", style: GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.bold, color: kDarkBlue)),
            const SizedBox(height: 20),
            Expanded(child: ListView(children: [
              _buildFaqTile("How do I submit?", "Tap the '+' button."),
              _buildFaqTile("Is it anonymous?", "Yes, if selected."),
            ]))
          ],
        ),
      ),
    );
  }

  void _showRateAppDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text("Rate App", style: GoogleFonts.poppins()),
        content: Text("Coming soon!", style: GoogleFonts.poppins()),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text("OK"))],
      )
    );
  }

  void _showPrivacySheet() {
    showModalBottomSheet(
      context: context,
      builder: (_) => Container(
        height: 300,
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Text("Privacy Policy", style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            Text("Your data is secure.", style: GoogleFonts.poppins()),
          ],
        ),
      )
    );
  }

  // --- HELPER WIDGETS ---
  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: GoogleFonts.poppins(color: kWhite)),
        duration: const Duration(seconds: 2),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Widget _buildTextField(String label, TextEditingController controller, IconData icon) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.grey[700])),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          decoration: InputDecoration(
            prefixIcon: Icon(icon, color: Colors.grey[400], size: 20),
            filled: true,
            fillColor: Colors.grey[50],
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
          style: GoogleFonts.poppins(color: kDarkBlue),
        ),
      ],
    );
  }

  void _handleUpgradeToPro() => _showSnackBar('Upgrade to Pro coming soon!', primaryGreen);

  Widget _buildFaqTile(String question, String answer) {
    return ExpansionTile(
      title: Text(question, style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
      children: [Padding(padding: const EdgeInsets.all(16.0), child: Text(answer))],
    );
  }

  // --- UI BUILD ---
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kLightBg,
      appBar: AppBar(
        backgroundColor: kLightBg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: Text(
          'Profile',
          style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold, color: kDarkBlue),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
        child: Column(
          children: [
            _buildProfileHeader(),
            const SizedBox(height: 30),

            _buildSectionHeader("Account Settings"),
            _buildMenuContainer([
              _buildMenuItem(
                icon: Icons.person_outline_rounded,
                text: "Edit Profile",
                subtitle: "Name, Email, Photo",
                onTap: _showEditProfileSheet
              ),
              _buildDivider(),
              _buildMenuItem(
                icon: Icons.lock_clock_outlined,
                text: "Change Password",
                subtitle: "Update via App",
                onTap: _showChangePasswordDialog
              ),
              _buildDivider(),
              _buildMenuItem(
                icon: Icons.upgrade_rounded,
                text: "Upgrade to Pro",
                iconColor: primaryGreen,
                onTap: _handleUpgradeToPro
              ),
            ]),

            const SizedBox(height: 25),

            _buildSectionHeader("Information"),
            _buildMenuContainer([
              _buildMenuItem(
                icon: Icons.support_agent_rounded,
                text: "Help Center",
                onTap: _showHelpCenterSheet,
              ),
              _buildDivider(),
              _buildMenuItem(
                icon: Icons.star_outline_rounded,
                text: "Rate GoReport",
                iconColor: Colors.orange,
                onTap: _showRateAppDialog,
              ),
              _buildDivider(),
              _buildMenuItem(
                icon: Icons.lock_outline_rounded,
                text: "Data Privacy & Security",
                onTap: _showPrivacySheet,
              ),
            ]),

            const SizedBox(height: 25),

            // Statistics Section
            _buildAccountStatistics(),

            const SizedBox(height: 40),

            TextButton(
              onPressed: _showLogoutDialog,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 30),
                backgroundColor: const Color(0xFFFFE5E5),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.logout_rounded, color: kRedLogout, size: 20),
                  const SizedBox(width: 10),
                  Text(
                    'Log Out',
                    style: GoogleFonts.poppins(color: kRedLogout, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
           
            const SizedBox(height: 30),
            Text(
              "Version 1.0.4 • GoReport Public",
              style: GoogleFonts.poppins(color: Colors.grey[400], fontSize: 12),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  // --- WIDGET BUILDERS ---

  Widget _buildProfileHeader() {
    return Column(
      children: [
        Stack(
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
                boxShadow: [
                  BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 20, offset: const Offset(0, 10))
                ]
              ),
              child: CircleAvatar(
                radius: 55,
                backgroundColor: Colors.grey[200],
                backgroundImage: _profileImage != null
                    ? FileImage(_profileImage!) as ImageProvider
                    : null,
                child: _profileImage == null ? Icon(Icons.person, size: 50, color: Colors.grey[400]) : null,
              ),
            ),
            Positioned(
              bottom: 0, right: 0,
              child: GestureDetector(
                onTap: _pickImage,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: primaryGreen,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: const Icon(Icons.camera_alt_rounded, size: 18, color: kDarkBlue),
                ),
              ),
            )
          ],
        ),
        const SizedBox(height: 16),
        Text(
          _name,
          style: GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.bold, color: kDarkBlue),
        ),
        const SizedBox(height: 4),
        Text(
          _email,
          style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey[600], fontWeight: FontWeight.w500),
        ),
      ],
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 10, bottom: 10),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          title.toUpperCase(),
          style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey[400], letterSpacing: 1.2),
        ),
      ),
    );
  }

  Widget _buildMenuContainer(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: kWhite,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(color: Colors.grey.withOpacity(0.05), blurRadius: 20, offset: const Offset(0, 10))
        ]
      ),
      child: Column(children: children),
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required String text,
    String? subtitle,
    required VoidCallback onTap,
    Color? iconColor,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: const Color(0xFFF5F6FA), borderRadius: BorderRadius.circular(12)),
                child: Icon(icon, color: iconColor ?? kDarkBlue, size: 22),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      text,
                      style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w600, color: kDarkBlue),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle,
                        style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w400, color: Colors.grey[500]),
                      ),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_ios_rounded, size: 16, color: Colors.grey[300]),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDivider() {
    return Divider(height: 1, thickness: 1, color: Colors.grey[100], indent: 68, endIndent: 20);
  }

  Widget _buildAccountStatistics() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'ACCOUNT STATISTICS',
                style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey[400], letterSpacing: 1.2),
              ),
             
              DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selectedTimeRange,
                  icon: const Icon(Icons.keyboard_arrow_down, size: 16, color: primaryGreen),
                  style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600, color: primaryGreen),
                  onChanged: (String? newValue) {
                    if (newValue != null) {
                      setState(() {
                        _selectedTimeRange = newValue;
                      });
                      _fetchRealStats();
                    }
                  },
                  items: <String>['All Time', 'This Year', 'This Month']
                      .map<DropdownMenuItem<String>>((String value) {
                    return DropdownMenuItem<String>(
                      value: value,
                      child: Text(value),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
       
        const SizedBox(height: 10),

        if (_isLoadingStats)
          const Center(child: Padding(
            padding: EdgeInsets.all(20.0),
            child: CircularProgressIndicator(color: primaryGreen),
          ))
        else
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.5,
            children: [
              _buildStatCard('Total Reports', '$_statTotalReports', Colors.green[50]!, Colors.green[700]!),
              _buildStatCard('Saved', '$_statSaved', Colors.blue[50]!, Colors.blue[700]!),
              _buildStatCard('Impact (DLs)', '$_statDownloads', Colors.purple[50]!, Colors.purple[700]!),
              _buildStatCard('Public', '$_statPublic', Colors.yellow[50]!, Colors.yellow[800]!),
            ],
          ),
      ],
    );
  }

  Widget _buildStatCard(String label, String count, Color bgColor, Color textColor) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.grey.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 5))
        ]
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            style: GoogleFonts.poppins(fontSize: 13, color: Colors.grey[700], fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 8),
          Text(
            count,
            style: GoogleFonts.poppins(fontSize: 28, fontWeight: FontWeight.bold, color: textColor),
          ),
        ],
      ),
    );
  }
}