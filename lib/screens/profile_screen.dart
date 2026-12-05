import 'package:flutter/material.dart';
import '../utils/colors.dart';
import '../utils/routes.dart';
import '../services/auth_service.dart';
import 'ai_chat_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  void initState() {
    super.initState();
    _refreshUser();
  }

  /// Sinkronkan data profil dengan server (rating, foto, dll).
  Future<void> _refreshUser() async {
    try {
      await AuthService().refreshCurrentUser();
      if (mounted) setState(() {});
    } catch (_) {
      // Tetap tampilkan data yang sudah ada jika gagal.
    }
  }

  Future<void> _openEditProfile() async {
    await Navigator.pushNamed(context, AppRoutes.editProfile);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService().currentUser;

    if (user == null) {
      return const Scaffold(body: Center(child: Text('Pengguna tidak ditemukan')));
    }

    return Scaffold(
      backgroundColor: AppColors.putih,
      appBar: AppBar(
        backgroundColor: AppColors.biruNavy,
        elevation: 0,
        title: const Text(
          'Profil',
          style: TextStyle(
            color: AppColors.putih,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 30),
            Center(
              child: GestureDetector(
                onTap: _openEditProfile,
                child: Stack(
                  children: [
                    CircleAvatar(
                      radius: 55,
                      backgroundColor: AppColors.kuningLogo,
                      child: CircleAvatar(
                        radius: 51,
                        backgroundColor: AppColors.putih,
                        backgroundImage: (user.profileImage != null && user.profileImage!.isNotEmpty)
                            ? NetworkImage(user.profileImage!)
                            : null,
                        child: (user.profileImage != null && user.profileImage!.isNotEmpty)
                            ? null
                            : Text(
                                user.username.isNotEmpty ? user.username[0].toUpperCase() : 'U',
                                style: const TextStyle(fontSize: 40, fontWeight: FontWeight.bold, color: AppColors.biruNavy),
                              ),
                      ),
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Container(
                        height: 35,
                        width: 35,
                        decoration: BoxDecoration(
                          color: AppColors.kuningLogo,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.putih, width: 2),
                        ),
                        child: const Icon(
                          Icons.edit,
                          color: AppColors.biruNavy,
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              user.username,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: AppColors.biruNavy,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${user.email} | ${user.phone}',
              style: const TextStyle(
                fontSize: 14,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.kuningLogo.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                user.role == 'penyedia' ? 'Penyedia Jasa' : (user.role == 'admin' ? 'Administrator' : 'Customer'),
                style: const TextStyle(
                  color: AppColors.biruNavy,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
            const SizedBox(height: 30),
            const Divider(thickness: 1, color: Colors.black12),
            _buildProfileMenu(
              context,
              icon: Icons.person_outline,
              title: 'Informasi Akun',
              onTap: _openEditProfile,
            ),
            _buildProfileMenu(
              context,
              icon: Icons.history,
              title: 'Riwayat Transaksi',
              onTap: () => Navigator.pushNamed(context, AppRoutes.transaction),
            ),
            _buildProfileMenu(
              context,
              icon: Icons.help_outline,
              title: 'Pusat Bantuan',
              onTap: () => _showHelpDialog(context, user.role),
            ),
            const Divider(thickness: 1, color: Colors.black12),
            _buildProfileMenu(
              context,
              icon: Icons.logout,
              title: 'Keluar',
              isLogout: true,
              onTap: () => _showLogoutDialog(context),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileMenu(BuildContext context, {required IconData icon, required String title, bool isLogout = false, required VoidCallback onTap}) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: isLogout
              ? AppColors.merahError.withValues(alpha: 0.1)
              : AppColors.biruNavy.withValues(alpha: 0.1),
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          color: isLogout ? AppColors.merahError : AppColors.biruNavy,
          size: 24,
        ),
      ),
      title: Text(
        title,
        style: TextStyle(
          color: isLogout ? AppColors.merahError : Colors.black87,
          fontWeight: FontWeight.w600,
          fontSize: 16,
        ),
      ),
      trailing: isLogout
          ? null
          : const Icon(
        Icons.arrow_forward_ios,
        size: 16,
        color: Colors.grey,
      ),
      onTap: onTap,
    );
  }

  void _showHelpDialog(BuildContext context, String role) {
    final isPenyedia = role == 'penyedia';
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'Pusat Bantuan',
          style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.biruNavy),
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isPenyedia ? 'Panduan Penyedia Jasa:' : 'Panduan Pelanggan:',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
              const SizedBox(height: 8),
              Text(
                isPenyedia
                    ? '1. Kelola daftar layanan dan opsi tambahan melalui tab Jasa Saya.\n'
                      '2. Terima atau tolak pesanan masuk melalui tab Booking.\n'
                      '3. Perbarui status pekerjaan agar pelanggan mendapat notifikasi.'
                    : '1. Pilih layanan di Beranda atau gunakan menu Cari.\n'
                      '2. Diskusikan detail kebutuhan lewat fitur Chat sebelum memesan.\n'
                      '3. Pesanan masih dapat dibatalkan selama statusnya Menunggu.',
                style: const TextStyle(fontSize: 13, height: 1.45),
              ),
              const SizedBox(height: 12),
              const Text(
                'Kendala akun atau transaksi dapat dilaporkan ke support@kamikerjain.id.',
                style: TextStyle(fontSize: 12, color: AppColors.abuText),
              ),
            ],
          ),
        ),
        actions: [
          if (role == 'customer')
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AiChatScreen()),
                );
              },
              child: const Text('Tanya Kami AI', style: TextStyle(color: AppColors.biruNavy)),
            ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.biruNavy,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Tutup', style: TextStyle(color: AppColors.putih)),
          ),
        ],
      ),
    );
  }

  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Keluar'),
        content: const Text('Apakah Anda yakin ingin keluar dari akun ini?'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () async {
              await AuthService().logout();
              if (!context.mounted) return;
              Navigator.pushNamedAndRemoveUntil(context, AppRoutes.login, (route) => false);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.merahError,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Keluar', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}