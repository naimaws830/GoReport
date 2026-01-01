import 'dart:io'; // Required for File handling
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart'; // Required for Image Picker
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// --- AUTH & SCREENS IMPORTS ---
import '../auth/login_screen.dart';
import '../../help_center/help_center_screen.dart';
import '../../data_security_screen.dart';
import '../common/change_language_screen.dart';
import '../../services/language_service.dart';

// --- UNIFIED COLORS ---
const Color primaryGreen = Color(0xFF67E83D);
const Color kDarkBlue = Color(0xFF1E1E2C);
const Color kRedLogout = Color(0xFFFF5252);
const Color kLightBg = Color(0xFFF8F9FD);
const Color kWhite = Colors.white;

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  // --- STATE VARIABLES ---
  String _userName = "Loading...";
  String _userEmail = "Loading...";
  String _userPhone = "+60 12-345 6789";
  bool _notificationsEnabled = true;
  bool _isLoading = true;

  // --- IMAGE PICKER STATE ---
  File? _imageFile;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _fetchAdminData();
  }

  Future<void> _fetchAdminData() async {
    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user != null) {
        // Fetch user data from Firestore
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();

        if (userDoc.exists) {
          final data = userDoc.data();
          setState(() {
            _userName = data?['fullName'] ?? data?['name'] ?? 'Admin User';
            _userEmail = data?['email'] ?? user.email ?? 'No email';
            _isLoading = false;
          });
        } else {
          // If no document exists, use Firebase Auth email
          setState(() {
            _userName = user.displayName ?? 'Admin User';
            _userEmail = user.email ?? 'No email';
            _isLoading = false;
          });
        }
      } else {
        setState(() {
          _userName = 'Guest';
          _userEmail = 'Not logged in';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _userName = 'Error loading data';
        _userEmail = 'Please try again';
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load profile: $e'),
            backgroundColor: kRedLogout,
          ),
        );
      }
    }
  }

  Future<void> _pickImage() async {
    try {
      final XFile? pickedFile = await _picker.pickImage(source: ImageSource.gallery);
      if (pickedFile != null) {
        setState(() {
          _imageFile = File(pickedFile.path);
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to pick image: $e"), backgroundColor: kRedLogout),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Language>(
      valueListenable: languageNotifier,
      builder: (context, language, child) {
        String t(String key) => AppLocalizations.t(key, language.languageCode);

        return Scaffold(
          backgroundColor: kLightBg,
          appBar: AppBar(
            backgroundColor: kLightBg,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            centerTitle: true,
            automaticallyImplyLeading: false,
            title: Text(
              t('profile'),
              style: GoogleFonts.poppins(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: kDarkBlue
              ),
            ),
          ),
          body: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
            child: Column(
              children: [
                // 1. PROFILE HEADER
                FadeInSlide(
                  delay: 0,
                  child: _buildProfileHeader(),
                ),

                const SizedBox(height: 30),

                // 2. SETTINGS SECTION
                FadeInSlide(
                  delay: 0.1,
                  child: Column(
                    children: [
                      _buildSectionHeader("Account Settings"),
                      _buildMenuContainer([
                        _buildMenuItem(
                          icon: Icons.person_outline_rounded,
                          text: "Edit Profile",
                          subtitle: "Name, Email, Phone, Photo",
                          onTap: () => _showEditProfileSheet(context),
                        ),
                        _buildDivider(),
                        _buildMenuItem(
                          icon: Icons.notifications_outlined,
                          text: "Push Notifications",
                          subtitle: _notificationsEnabled ? "On" : "Off",
                          trailing: Switch(
                            value: _notificationsEnabled,
                            onChanged: (val) {
                              setState(() => _notificationsEnabled = val);
                              ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(val ? "Notifications Enabled" : "Notifications Disabled"),
                                    duration: const Duration(seconds: 1),
                                    behavior: SnackBarBehavior.floating,
                                    backgroundColor: kDarkBlue,
                                  )
                              );
                            },
                            activeColor: kDarkBlue,
                            activeTrackColor: primaryGreen,
                            inactiveThumbColor: Colors.white,
                            inactiveTrackColor: Colors.grey[200],
                          ),
                          onTap: () {},
                        ),
                        _buildDivider(),
                        _buildMenuItem(
                          icon: Icons.language,
                          text: t('change_lang'),
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ChangeLanguageScreen())),
                        ),
                      ]),
                    ],
                  ),
                ),

                const SizedBox(height: 25),

                // 3. INFORMATION SECTION
                FadeInSlide(
                  delay: 0.2,
                  child: Column(
                    children: [
                      _buildSectionHeader("Information"),
                      _buildMenuContainer([
                        _buildMenuItem(
                          icon: Icons.info_outline_rounded,
                          text: "About GoReport",
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AboutScreen())),
                        ),
                        _buildDivider(),
                        _buildMenuItem(
                          icon: Icons.support_agent_rounded,
                          text: t('help_center'),
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HelpCenterScreen())),
                        ),
                        _buildDivider(),
                        _buildMenuItem(
                          icon: Icons.lock_outline_rounded,
                          text: t('privacy'),
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DataSecurityScreen())),
                        ),
                      ]),
                    ],
                  ),
                ),

                const SizedBox(height: 40),

                // 4. LOGOUT
                FadeInSlide(
                  delay: 0.3,
                  child: TextButton(
                    onPressed: () => _showLogoutDialog(context, t),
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
                          t('logout'),
                          style: GoogleFonts.poppins(color: kRedLogout, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 30),
                FadeInSlide(
                  delay: 0.4,
                  child: Text(
                    "Version 1.0.4 • GoReport",
                    style: GoogleFonts.poppins(color: Colors.grey[400], fontSize: 12),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        );
      },
    );
  }

  // --- WIDGETS ---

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
                backgroundImage: _imageFile != null
                    ? FileImage(_imageFile!) as ImageProvider
                    : const NetworkImage("https://i.pravatar.cc/300"),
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
          _userName,
          style: GoogleFonts.poppins(
              fontSize: 22, fontWeight: FontWeight.bold, color: kDarkBlue
          ),
        ),
        const SizedBox(height: 4),
        Text(
          _userEmail,
          style: GoogleFonts.poppins(
              fontSize: 14, color: Colors.grey[600], fontWeight: FontWeight.w500
          ),
        ),
        Text(
          _userPhone,
          style: GoogleFonts.poppins(
              fontSize: 14, color: Colors.grey[500], fontWeight: FontWeight.w400
          ),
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
          style: GoogleFonts.poppins(
              fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey[400], letterSpacing: 1.2
          ),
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
    Widget? trailing,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: (trailing != null && trailing is Switch) ? null : onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                    color: const Color(0xFFF5F6FA),
                    borderRadius: BorderRadius.circular(12)
                ),
                child: Icon(icon, color: kDarkBlue, size: 22),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      text,
                      style: GoogleFonts.poppins(
                          fontSize: 15, fontWeight: FontWeight.w600, color: kDarkBlue),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle,
                        style: GoogleFonts.poppins(
                            fontSize: 12, fontWeight: FontWeight.w400, color: Colors.grey[500]),
                      ),
                  ],
                ),
              ),
              trailing ?? Icon(Icons.arrow_forward_ios_rounded, size: 16, color: Colors.grey[300]),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDivider() {
    return Divider(height: 1, thickness: 1, color: Colors.grey[100], indent: 68, endIndent: 20);
  }

  // --- EDIT PROFILE SHEET ---
  void _showEditProfileSheet(BuildContext context) {
    final nameController = TextEditingController(text: _userName);
    final emailController = TextEditingController(text: _userEmail);
    final phoneController = TextEditingController(text: _userPhone);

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

                  // Image Picker in Modal
                  Center(
                    child: Stack(
                      children: [
                        CircleAvatar(
                          radius: 40,
                          backgroundColor: Colors.grey[200],
                          backgroundImage: _imageFile != null
                              ? FileImage(_imageFile!) as ImageProvider
                              : const NetworkImage("https://i.pravatar.cc/300"),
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
                              child: const Icon(Icons.edit, size: 14, color: kDarkBlue),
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
                  const SizedBox(height: 16),
                  _buildTextField("Phone Number", phoneController, Icons.phone_outlined),

                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton(
                      onPressed: () {
                        setState(() {
                          _userName = nameController.text;
                          _userEmail = emailController.text;
                          _userPhone = phoneController.text;
                        });
                        Navigator.pop(context);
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

  // --- LOGOUT DIALOG ---
  void _showLogoutDialog(BuildContext context, String Function(String) t) {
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
              Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: kRedLogout.withOpacity(0.1), shape: BoxShape.circle), child: const Icon(Icons.logout, color: kRedLogout, size: 32)),
              const SizedBox(height: 20),
              Text(t('logout'), style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.bold, color: kDarkBlue)),
              const SizedBox(height: 8),
              Text(t('logout_confirm') == 'logout_confirm' ? "Are you sure you want to log out?" : t('logout_confirm'), textAlign: TextAlign.center, style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey)),
              const SizedBox(height: 30),
              Row(
                children: [
                  Expanded(child: TextButton(onPressed: () => Navigator.pop(context), child: Text(t('cancel'), style: GoogleFonts.poppins(color: Colors.grey[600], fontWeight: FontWeight.w600)))),
                  const SizedBox(width: 12),
                  Expanded(child: ElevatedButton(onPressed: () => Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (context) => const LoginScreen()), (route) => false), style: ElevatedButton.styleFrom(backgroundColor: kRedLogout, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))), child: Text(t('logout'), style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600)))),
                ],
              )
            ],
          ),
        ),
      ),
    );
  }
}

// ==========================================
//   NEW SCREEN: ABOUT GOREPORT
// ==========================================
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20, color: kDarkBlue),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text("About GoReport", style: GoogleFonts.poppins(color: kDarkBlue, fontWeight: FontWeight.bold, fontSize: 18)),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 20),
            Container(
              width: 100, height: 100,
              decoration: BoxDecoration(color: primaryGreen.withOpacity(0.2), borderRadius: BorderRadius.circular(20)),
              child: const Icon(Icons.auto_graph_rounded, size: 50, color: kDarkBlue),
            ),
            const SizedBox(height: 20),
            Text("GoReport App", style: GoogleFonts.poppins(fontSize: 24, fontWeight: FontWeight.bold, color: kDarkBlue)),
            Text("Version 1.0.4", style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey)),
            const SizedBox(height: 40),
            Text(
              "GoReport is a comprehensive management tool designed to streamline administrative tasks, schedule monitoring, and report generation for efficient workflow.",
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(fontSize: 15, color: Colors.grey[700], height: 1.6),
            ),
            const Spacer(),
            Text("© 2024 GoReport Inc.", style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[400])),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}

// --- ANIMATION HELPER ---
class FadeInSlide extends StatelessWidget {
  final Widget child;
  final double delay;
  const FadeInSlide({super.key, required this.child, required this.delay});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        double delayedValue = (value - (delay * 0.2)).clamp(0.0, 1.0);
        delayedValue = (delayedValue * (1 / (1 - (delay * 0.2)))).clamp(0.0, 1.0);
        return Opacity(
          opacity: delayedValue,
          child: Transform.translate(
            offset: Offset(0, 20 * (1 - delayedValue)),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}