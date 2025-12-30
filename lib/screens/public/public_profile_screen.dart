import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart'; // To save text data
import 'package:path_provider/path_provider.dart'; // To find where to save image
import 'package:path/path.dart' as path; // To help with file naming

// --- COLORS ---
const Color primaryGreen = Color(0xFF67E83D);
const Color kDarkBlue = Color(0xFF1E1E2C);
const Color kBlue = Color(0xFF2962FF);
const Color kLightBg = Color(0xFFF8F9FD);

class PublicProfileScreen extends StatefulWidget {
  const PublicProfileScreen({super.key});

  @override
  State<PublicProfileScreen> createState() => _PublicProfileScreenState();
}

class _PublicProfileScreenState extends State<PublicProfileScreen> {
  // --- STATE VARIABLES ---
  String _name = 'Raynold Anak Kabai';
  String _email = '100853@siswa.unimas.my';
  File? _profileImage;
  
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _loadProfileData(); // Load saved data when app starts
  }

  // --- LOGIC: LOAD SAVED DATA ---
  Future<void> _loadProfileData() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _name = prefs.getString('userName') ?? 'raynold Anak Kabai';
      _email = prefs.getString('userEmail') ?? '100853@siswa.unimas.my';
      
      String? imagePath = prefs.getString('userImagePath');
      if (imagePath != null && File(imagePath).existsSync()) {
        _profileImage = File(imagePath);
      }
    });
  }

  // --- LOGIC: SAVE TEXT DATA ---
  Future<void> _saveProfileText(String newName, String newEmail) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('userName', newName);
    await prefs.setString('userEmail', newEmail);
  }

  // --- LOGIC: PICK AND SAVE IMAGE ---
  Future<void> _pickImage() async {
    try {
      final XFile? pickedFile = await _picker.pickImage(source: ImageSource.gallery);
      
      if (pickedFile != null) {
        // 1. Get the app's local document directory
        final directory = await getApplicationDocumentsDirectory();
        
        // 2. Create a permanent path for the image
        // We use the current time to ensure a unique filename
        final String fileName = 'profile_${DateTime.now().millisecondsSinceEpoch}.jpg';
        final String newPath = path.join(directory.path, fileName);
        
        // 3. Copy the picked image to the permanent location
        final File localImage = await File(pickedFile.path).copy(newPath);

        // 4. Save the new path to SharedPreferences
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('userImagePath', newPath);

        setState(() {
          _profileImage = localImage;
        });
        
        _showSnackBar('Profile picture updated and saved!', primaryGreen);
      }
    } catch (e) {
      debugPrint("Error picking image: $e");
      _showSnackBar('Failed to update image', Colors.red);
    }
  }

  // --- LOGIC: EDIT DIALOG ---
  void _showEditProfileDialog() {
    final TextEditingController nameController = TextEditingController(text: _name);
    final TextEditingController emailController = TextEditingController(text: _email);

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text('Edit Profile', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: kDarkBlue)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: InputDecoration(
                  labelText: 'Full Name',
                  labelStyle: GoogleFonts.poppins(fontSize: 14),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: emailController,
                decoration: InputDecoration(
                  labelText: 'Email',
                  labelStyle: GoogleFonts.poppins(fontSize: 14),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Cancel', style: GoogleFonts.poppins(color: Colors.grey)),
            ),
            ElevatedButton(
              onPressed: () async {
                // Update State
                setState(() {
                  _name = nameController.text;
                  _email = emailController.text;
                });
                
                // Save to Storage
                await _saveProfileText(nameController.text, emailController.text);
                
                if (mounted) {
                  Navigator.pop(context);
                  _showSnackBar('Profile saved successfully', primaryGreen);
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: kDarkBlue,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: Text('Save', style: GoogleFonts.poppins(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: GoogleFonts.poppins(color: kDarkBlue)),
        duration: const Duration(seconds: 2),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // --- MOCK ACTIONS ---
  void _handleLogout() async {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text('Log Out', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: kDarkBlue)),
          content: Text('Are you sure you want to log out?', style: GoogleFonts.poppins()),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Cancel', style: GoogleFonts.poppins(color: Colors.grey[600])),
            ),
            TextButton(
              onPressed: () async {
                // Optional: Clear data on logout if you want?
                // final prefs = await SharedPreferences.getInstance();
                // await prefs.clear(); 
                
                Navigator.pop(context);
                _showSnackBar('Logged out successfully', kDarkBlue);
              },
              child: Text('Log Out', style: GoogleFonts.poppins(color: Colors.red, fontWeight: FontWeight.w600)),
            ),
          ],
        );
      },
    );
  }

  // ... (Other simple handlers remain the same)
  void _handleUpgradeToPro() => _showSnackBar('Upgrade to Pro coming soon!', primaryGreen);
  void _handleHelpCenter() => _showSnackBar('Opening Help Center...', kBlue);
  void _handleRateApp() => _showSnackBar('Thank you for rating GoReport!', primaryGreen);
  void _handlePrivacySecurity() => _showSnackBar('Opening Privacy & Security settings...', kDarkBlue);

  // --- UI BUILD ---
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Text(
          'Profile',
          style: GoogleFonts.poppins(color: kDarkBlue, fontSize: 24, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.search, color: kDarkBlue),
            onPressed: () {},
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            _buildProfileHeader(),
            const SizedBox(height: 32),
            _buildMenuOptions(),
            const SizedBox(height: 32),
            _buildAccountStatistics(),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileHeader() {
    return Column(
      children: [
        GestureDetector(
          onTap: _pickImage,
          child: Stack(
            children: [
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.grey[200],
                  border: Border.all(color: Colors.white, width: 4),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, 5))
                  ],
                  image: _profileImage != null
                      ? DecorationImage(
                          image: FileImage(_profileImage!),
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
                child: _profileImage == null
                    ? Icon(Icons.person, size: 50, color: Colors.grey[400])
                    : null,
              ),
              Positioned(
                bottom: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: const BoxDecoration(
                    color: primaryGreen,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.camera_alt, color: kDarkBlue, size: 16),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(
          _name,
          textAlign: TextAlign.center,
          style: GoogleFonts.poppins(fontSize: 24, fontWeight: FontWeight.bold, color: kDarkBlue, height: 1.3),
        ),
        const SizedBox(height: 8),
        Text(
          _email,
          style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey[600]),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              onPressed: () {},
              icon: const Icon(Icons.notifications_outlined, color: kDarkBlue),
              style: IconButton.styleFrom(backgroundColor: kLightBg, padding: const EdgeInsets.all(12)),
            ),
            const SizedBox(width: 16),
            IconButton(
              onPressed: _showEditProfileDialog,
              icon: const Icon(Icons.edit_outlined, color: kDarkBlue),
              style: IconButton.styleFrom(backgroundColor: kLightBg, padding: const EdgeInsets.all(12)),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMenuOptions() {
    return Column(
      children: [
        _buildMenuTile(
          icon: Icons.upgrade,
          iconColor: primaryGreen,
          iconBgColor: primaryGreen.withOpacity(0.2),
          title: 'Upgrade to GoReport Pro',
          onTap: _handleUpgradeToPro,
        ),
        const SizedBox(height: 12),
        _buildMenuTile(
          icon: Icons.help_outline,
          iconColor: kDarkBlue,
          iconBgColor: Colors.blue[50]!,
          title: 'Help Center',
          onTap: _handleHelpCenter,
        ),
        const SizedBox(height: 12),
        _buildMenuTile(
          icon: Icons.star_outline,
          iconColor: Colors.orange,
          iconBgColor: Colors.orange[50]!,
          title: 'Rate GoReport',
          onTap: _handleRateApp,
        ),
        const SizedBox(height: 12),
        _buildMenuTile(
          icon: Icons.visibility_outlined,
          iconColor: Colors.purple,
          iconBgColor: Colors.purple[50]!,
          title: 'Data Privacy & Security',
          onTap: _handlePrivacySecurity,
        ),
        const SizedBox(height: 12),
        _buildMenuTile(
          icon: Icons.logout,
          iconColor: Colors.red,
          iconBgColor: Colors.red[50]!,
          title: 'Log out',
          titleColor: Colors.red,
          onTap: _handleLogout,
        ),
      ],
    );
  }

  Widget _buildMenuTile({
    required IconData icon,
    required Color iconColor,
    required Color iconBgColor,
    required String title,
    Color? titleColor,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: ListTile(
        onTap: onTap,
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(color: iconBgColor, shape: BoxShape.circle),
          child: Icon(icon, color: iconColor, size: 20),
        ),
        title: Text(
          title,
          style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w500, color: titleColor ?? kDarkBlue),
        ),
        trailing: Icon(Icons.chevron_right, color: Colors.grey[400]),
      ),
    );
  }

  Widget _buildAccountStatistics() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Account Statistics',
          style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold, color: kDarkBlue),
        ),
        const SizedBox(height: 16),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.5,
          children: [
            _buildStatCard('Total Reports', '6', Colors.green[50]!, Colors.green[700]!),
            _buildStatCard('Saved', '3', Colors.blue[50]!, Colors.blue[700]!),
            _buildStatCard('Downloaded', '3', Colors.purple[50]!, Colors.purple[700]!),
            _buildStatCard('Public', '5', Colors.yellow[50]!, Colors.yellow[800]!),
          ],
        ),
      ],
    );
  }

  Widget _buildStatCard(String label, String count, Color bgColor, Color textColor) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(12)),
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