import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import '../../services/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/routes.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final AuthService _authService = AuthService();

  List<UserModel> _pendingProviders = [];
  List<UserModel> _approvedProviders = [];
  List<UserModel> _allUsers = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _openCv(String url) async {
    final ok = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak bisa membuka berkas CV.')),
      );
    }
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = _allUsers.isEmpty;
      _error = null;
    });
    try {
      final users = await _authService.getAllUsers();
      if (!mounted) return;
      setState(() {
        _allUsers = users;
        _pendingProviders = users
            .where((u) => u.role == 'penyedia' && u.status == 'pending')
            .toList();
        _approvedProviders = users
            .where((u) => u.role == 'penyedia' && u.status == 'approved')
            .toList();
        _isLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _isLoading = false;
      });
    }
  }

  Widget _buildError() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(_error!, textAlign: TextAlign.center),
          const SizedBox(height: 8),
          TextButton(onPressed: _loadData, child: const Text('Coba lagi')),
        ],
      ),
    );
  }

  void _showSnack(String message, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message), backgroundColor: color));
  }

  void _showApproveDialog(UserModel provider) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'Setujui Calon Penyedia?',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: AppColors.biruNavy,
          ),
        ),
        content: Text(
          'Apakah Anda yakin ingin menyetujui akun "${provider.username}" sebagai Penyedia Jasa resmi KamiKerjain?\n\n'
          'Setelah disetujui, mitra dapat langsung login dan mempublikasikan layanan jasanya.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Batal',
              style: TextStyle(color: AppColors.abuText),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await _authService.approveProvider(provider.id);
                _showSnack(
                  'Akun mitra "${provider.username}" berhasil disetujui',
                  AppColors.hijauSukses,
                );
              } on ApiException catch (e) {
                _showSnack(e.message, AppColors.merahError);
              }
              _loadData();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.hijauSukses,
            ),
            child: const Text(
              'Setujui',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showRejectDialog(UserModel provider) {
    final reasonController = TextEditingController(
      text: 'Dokumen CV / Portofolio belum memenuhi standar kualifikasi.',
    );
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'Tolak Pendaftaran Mitra',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: AppColors.merahError,
          ),
        ),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Tulis alasan penolakan untuk "${provider.username}":',
                style: const TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: reasonController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Alasan Penolakan',
                  border: OutlineInputBorder(),
                ),
                validator: (val) =>
                    val == null || val.isEmpty ? 'Alasan wajib diisi' : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Batal',
              style: TextStyle(color: AppColors.abuText),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              if (formKey.currentState!.validate()) {
                Navigator.pop(ctx);
                try {
                  await _authService.rejectProvider(
                    provider.id,
                    reasonController.text.trim(),
                  );
                  _showSnack(
                    'Pendaftaran mitra "${provider.username}" telah ditolak.',
                    AppColors.merahError,
                  );
                } on ApiException catch (e) {
                  _showSnack(e.message, AppColors.merahError);
                }
                _loadData();
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.merahError,
            ),
            child: const Text(
              'Tolak Pendaftaran',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showDocumentPreview(UserModel provider) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: const [
            Icon(Icons.picture_as_pdf, color: AppColors.merahError),
            SizedBox(width: 8),
            Text(
              'Verifikasi Dokumen CV',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.biruNavy,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Nama Berkas: ${provider.cvFileName ?? "CV_Dokumen.pdf"}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text('Kategori: ${provider.category ?? "Umum"}'),
            if (provider.cvFileUrl != null &&
                provider.cvFileUrl!.isNotEmpty) ...[
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => _openCv(provider.cvFileUrl!),
                  icon: const Icon(Icons.open_in_new, size: 16),
                  label: const Text('Buka CV'),
                ),
              ),
            ],
            const SizedBox(height: 8),
            const Text(
              'Portofolio & Riwayat Pengalaman:',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.abuMuda,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                provider.portfolioText ??
                    'Tidak ada deskripsi portofolio yang dilampirkan.',
                style: const TextStyle(fontSize: 12, height: 1.4),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                border: Border.all(color: Colors.green.shade300),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.verified_user,
                    color: AppColors.hijauSukses,
                    size: 16,
                  ),
                  SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Telah terunggah & siap diverifikasi oleh Administrator.',
                      style: TextStyle(
                        color: AppColors.hijauSukses,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Tutup',
              style: TextStyle(color: AppColors.biruNavy),
            ),
          ),
        ],
      ),
    );
  }

  void _showDeleteUserDialog(UserModel user) {
    final isProvider = user.role == 'penyedia';
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'Hapus Pengguna?',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: AppColors.merahError,
          ),
        ),
        content: Text(
          'Akun "${user.username}" (${user.email}) akan dihapus permanen dan tidak bisa login lagi.'
          '${isProvider ? '\n\nSemua jasa milik penyedia ini juga akan ikut dihapus.' : ''}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Batal',
              style: TextStyle(color: AppColors.abuText),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await _authService.deleteUser(user.id);
                _showSnack(
                  'Pengguna "${user.username}" berhasil dihapus',
                  AppColors.hijauSukses,
                );
              } on ApiException catch (e) {
                _showSnack(
                  e.statusCode == 500
                      ? 'Pengguna ini tidak dapat dihapus karena masih memiliki data terkait (mis. riwayat pesanan).'
                      : e.message,
                  AppColors.merahError,
                );
              }
              _loadData();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.merahError,
            ),
            child: const Text(
              'Hapus',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleLogout() async {
    await _authService.logout();
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(
      context,
      AppRoutes.login,
      (route) => false,
    );
  }

  void _showToggleActiveDialog(UserModel user, bool newValue) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          newValue ? 'Aktifkan Akun?' : 'Nonaktifkan Akun?',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: AppColors.biruNavy,
          ),
        ),
        content: Text(
          newValue
              ? 'Akun "${user.username}" akan bisa login dan dipakai lagi.'
              : 'Akun "${user.username}" tidak akan bisa login dan sesi yang sedang aktif akan terputus.'
                    '${user.role == 'penyedia' ? '\nJasa miliknya juga disembunyikan dari pencarian.' : ''}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Batal',
              style: TextStyle(color: AppColors.abuText),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await _authService.setUserActive(user.id, newValue);
                _showSnack(
                  newValue ? 'Akun diaktifkan' : 'Akun dinonaktifkan',
                  AppColors.hijauSukses,
                );
              } on ApiException catch (e) {
                _showSnack(e.message, AppColors.merahError);
              }
              _loadData();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: newValue
                  ? AppColors.hijauSukses
                  : AppColors.merahError,
            ),
            child: Text(
              newValue ? 'Aktifkan' : 'Nonaktifkan',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.abuMuda,
      appBar: AppBar(
        title: const Text(
          'Panel Administrator',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppColors.biruNavy,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white),
            tooltip: 'Keluar',
            onPressed: _handleLogout,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.kuningLogo,
          labelColor: AppColors.kuningLogo,
          unselectedLabelColor: Colors.white70,
          tabs: [
            Tab(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Verifikasi'),
                  if (_pendingProviders.isNotEmpty) ...[
                    const SizedBox(width: 6),
                    CircleAvatar(
                      radius: 9,
                      backgroundColor: AppColors.merahError,
                      child: Text(
                        _pendingProviders.length.toString(),
                        style: const TextStyle(
                          fontSize: 10,
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const Tab(text: 'Mitra Aktif'),
            const Tab(text: 'Semua User'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? _buildError()
          : Column(
              children: [
                // Ringkasan statistik
                Container(
                  padding: const EdgeInsets.all(12),
                  color: Colors.white,
                  child: Row(
                    children: [
                      _buildStatItem(
                        'Menunggu Verifikasi',
                        _pendingProviders.length.toString(),
                        Colors.orange,
                      ),
                      _buildStatItem(
                        'Mitra Terdaftar',
                        _approvedProviders.length.toString(),
                        AppColors.hijauSukses,
                      ),
                      _buildStatItem(
                        'Total Pengguna',
                        _allUsers.length.toString(),
                        AppColors.biruNavy,
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),

                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildPendingTab(),
                      _buildApprovedTab(),
                      _buildAllUsersTab(),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildStatItem(String label, String value, Color color) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11, color: AppColors.abuText),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyTab({
    required IconData icon,
    required Color iconColor,
    required String title,
    String? subtitle,
  }) {
    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 120),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 64, color: iconColor),
                const SizedBox(height: 12),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.abuText,
                      fontSize: 13,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Tab mitra menunggu verifikasi
  Widget _buildPendingTab() {
    if (_pendingProviders.isEmpty) {
      return _buildEmptyTab(
        icon: Icons.check_circle_outline,
        iconColor: AppColors.hijauSukses,
        title: 'Semua Pengajuan Telah Ditinjau!',
        subtitle: 'Tidak ada calon penyedia jasa yang menunggu verifikasi.',
      );
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: _pendingProviders.length,
        itemBuilder: (context, index) {
          final provider = _pendingProviders[index];
          return Card(
            margin: const EdgeInsets.only(bottom: 14),
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          provider.username,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.biruNavy,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.orange.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'Menunggu Verifikasi',
                          style: TextStyle(
                            color: Colors.orange,
                            fontWeight: FontWeight.bold,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Email: ${provider.email} • Telp: ${provider.phone}',
                    style: const TextStyle(
                      color: AppColors.abuText,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Kategori
                  Row(
                    children: [
                      const Icon(
                        Icons.category_outlined,
                        size: 16,
                        color: AppColors.biruNavy,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Bidang: ${provider.category ?? "Umum"}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                          color: AppColors.biruNavy,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Portofolio Box
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.abuMuda,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Portofolio & Pengalaman Kerja:',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 11,
                            color: AppColors.biruNavy,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          provider.portfolioText ?? 'Tidak dicantumkan.',
                          style: const TextStyle(fontSize: 12, height: 1.3),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),

                  // CV Document Button
                  OutlinedButton.icon(
                    onPressed: () => _showDocumentPreview(provider),
                    icon: const Icon(
                      Icons.attach_file,
                      size: 16,
                      color: AppColors.biruNavy,
                    ),
                    label: Text(
                      'Lampiran: ${provider.cvFileName ?? "CV_Berkas.pdf"}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.biruNavy,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.biruNavy),
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Divider(),

                  // Aksi: tolak atau setujui pendaftaran
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton(
                        onPressed: () => _showRejectDialog(provider),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.merahError,
                        ),
                        child: const Text('Tolak'),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton(
                        onPressed: () => _showApproveDialog(provider),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.hijauSukses,
                        ),
                        child: const Text(
                          'Setujui Akun',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // Tab mitra aktif
  Widget _buildApprovedTab() {
    if (_approvedProviders.isEmpty) {
      return _buildEmptyTab(
        icon: Icons.storefront_outlined,
        iconColor: AppColors.abuText,
        title: 'Belum ada mitra aktif',
        subtitle: 'Mitra yang sudah disetujui akan muncul di sini.',
      );
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: _approvedProviders.length,
        itemBuilder: (context, index) {
          final p = _approvedProviders[index];
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: AppColors.kuningLogo,
                child: Text(
                  p.username.isNotEmpty ? p.username[0].toUpperCase() : 'M',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.biruNavy,
                  ),
                ),
              ),
              title: Text(
                p.username,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text('${p.category ?? "Penyedia Jasa"} • ${p.email}'),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Switch(
                    value: p.isActive,
                    activeColor: AppColors.hijauSukses,
                    onChanged: (v) => _showToggleActiveDialog(p, v),
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.delete_outline,
                      color: AppColors.merahError,
                    ),
                    tooltip: 'Hapus pengguna',
                    onPressed: () => _showDeleteUserDialog(p),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // Tab semua pengguna
  Widget _buildAllUsersTab() {
    if (_allUsers.isEmpty) {
      return _buildEmptyTab(
        icon: Icons.people_outline,
        iconColor: AppColors.abuText,
        title: 'Belum ada pengguna terdaftar',
      );
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: _allUsers.length,
        itemBuilder: (context, index) {
          final u = _allUsers[index];
          Color roleColor = Colors.grey;
          if (u.role == 'admin') roleColor = Colors.purple;
          if (u.role == 'penyedia') roleColor = AppColors.biruNavy;
          if (u.role == 'customer') roleColor = AppColors.kuningLogo;

          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              title: Text(
                u.username,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(
                '${u.email} • Status: ${u.status.toUpperCase()}${u.isActive ? '' : ' • NONAKTIF'}',
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: roleColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      u.role.toUpperCase(),
                      style: TextStyle(
                        color: roleColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    ),
                  ),

                  if (u.role != 'admin')
                    Switch(
                      value: u.isActive,
                      activeColor: AppColors.hijauSukses,
                      onChanged: (v) => _showToggleActiveDialog(u, v),
                    ),
                  // Akun admin tidak bisa dihapus
                  if (u.role != 'admin')
                    IconButton(
                      icon: const Icon(
                        Icons.delete_outline,
                        color: AppColors.merahError,
                      ),
                      tooltip: 'Hapus pengguna',
                      onPressed: () => _showDeleteUserDialog(u),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
