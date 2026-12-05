import 'package:flutter/material.dart';
import 'package:kami_kerjain/models/booking_model.dart';
import 'package:kami_kerjain/services/auth_service.dart';
import 'package:kami_kerjain/services/booking_service.dart';
import 'package:kami_kerjain/services/chat_service.dart';
import 'package:kami_kerjain/services/api_client.dart';
import 'package:kami_kerjain/utils/colors.dart';
import 'package:kami_kerjain/utils/helpers.dart';
import 'package:kami_kerjain/screens/chat_detail_screen.dart';

class PenyediaBookingScreen extends StatefulWidget {
  const PenyediaBookingScreen({Key? key}) : super(key: key);

  @override
  _PenyediaBookingScreenState createState() => _PenyediaBookingScreenState();
}

class _PenyediaBookingScreenState extends State<PenyediaBookingScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final BookingService _bookingService = BookingService();
  final AuthService _authService = AuthService();
  List<BookingModel> myBookings = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadBookings();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadBookings() async {
    setState(() {
      _isLoading = myBookings.isEmpty;
      _error = null;
    });
    try {
      final list = await _bookingService.getMyBookings();
      if (!mounted) return;
      setState(() {
        myBookings = list;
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

  Future<void> _updateBookingStatus(String bookingId, String status) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _bookingService.updateBookingStatus(bookingId, status);
      messenger.showSnackBar(const SnackBar(content: Text('Status pesanan berhasil diperbarui')));
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message), backgroundColor: AppColors.merahError));
    }
    if (mounted) _loadBookings();
  }

  /// Buka chat dengan customer. Backend hanya membuat room dari sisi customer,
  /// jadi penyedia hanya bisa membuka room yang sudah dimulai customer.
  Future<void> _openChatWithCustomer(BookingModel b) async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      final room = await ChatService().findRoomWithCustomer(b.customerId);
      if (room == null) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Customer belum memulai percakapan. Chat bisa dimulai dari sisi customer.')),
        );
        return;
      }
      navigator.push(
        MaterialPageRoute(
          builder: (_) => ChatDetailScreen(
            chatRoomId: room.id,
            otherUserName: b.customerName,
            receiverId: b.customerId,
          ),
        ),
      );
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message), backgroundColor: AppColors.merahError));
    }
  }

  void _showConfirmationDialog(String bookingId, String title, String content, String newStatus) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal', style: TextStyle(color: AppColors.abuText)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _updateBookingStatus(bookingId, newStatus);
            },
            child: const Text('Ya', style: TextStyle(color: AppColors.biruNavy)),
          ),
        ],
      ),
    );
  }

  void _showCancelActiveOrderDialog(BookingModel booking) {
    String selectedReason = 'Kondisi di lokasi tidak sesuai dengan deskripsi pesanan';
    final List<String> cancelReasons = [
      'Kondisi di lokasi tidak sesuai dengan deskripsi pesanan',
      'Permintaan pembeli di luar cakupan pekerjaan awal',
      'Pembeli menolak penyesuaian biaya tambahan',
      'Kendala teknis / darurat di lokasi',
    ];

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: AppColors.merahError),
              SizedBox(width: 8),
              Expanded(
                child: Text('Batalkan Pesanan Ini?', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.merahError)),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Gunakan fitur ini jika kondisi aktual di lokasi berbeda dari pesanan atau pembeli meminta pekerjaan di luar kesepakatan:',
                style: TextStyle(fontSize: 12, color: AppColors.abuText),
              ),
              const SizedBox(height: 12),
              const Text('Pilih Alasan Pembatalan:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              const SizedBox(height: 6),
              ...cancelReasons.map((reason) => RadioListTile<String>(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text(reason, style: const TextStyle(fontSize: 12)),
                value: reason,
                groupValue: selectedReason,
                activeColor: AppColors.merahError,
                onChanged: (val) {
                  if (val != null) {
                    setDialogState(() => selectedReason = val);
                  }
                },
              )).toList(),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Kembali', style: TextStyle(color: AppColors.abuText)),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                _updateBookingStatus(booking.id, 'cancelled');
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Pesanan dibatalkan. Alasan: "$selectedReason"'),
                    backgroundColor: AppColors.merahError,
                  ),
                );
              },
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.merahError),
              child: const Text('Ya, Batalkan Pesanan', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final menunggu = myBookings.where((b) => b.status == 'pending').toList();
    final aktif = myBookings.where((b) => b.status == 'accepted' || b.status == 'in_progress').toList();
    final selesai = myBookings.where((b) => b.status == 'completed' || b.status == 'rejected' || b.status == 'cancelled').toList();

    return Scaffold(
      backgroundColor: AppColors.abuMuda,
      appBar: AppBar(
        title: const Text('Daftar Booking Masuk', style: TextStyle(color: AppColors.putih)),
        backgroundColor: AppColors.biruNavy,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.kuningLogo,
          labelColor: AppColors.kuningLogo,
          unselectedLabelColor: AppColors.putih,
          tabs: const [
            Tab(text: 'Menunggu'),
            Tab(text: 'Aktif'),
            Tab(text: 'Selesai'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(_error!, textAlign: TextAlign.center),
                      const SizedBox(height: 8),
                      TextButton(onPressed: _loadBookings, child: const Text('Coba lagi')),
                    ],
                  ),
                )
              : TabBarView(
                  controller: _tabController,
                  children: [
                    _buildBookingList(menunggu, isMenunggu: true),
                    _buildBookingList(aktif, isAktif: true),
                    _buildBookingList(selesai),
                  ],
                ),
    );
  }

  Widget _buildBookingList(List<BookingModel> bookings, {bool isMenunggu = false, bool isAktif = false}) {
    if (bookings.isEmpty) {
      return RefreshIndicator(
        onRefresh: _loadBookings,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            SizedBox(height: 120),
            Center(child: Text('Tidak ada data booking', style: TextStyle(color: AppColors.abuText))),
          ],
        ),
      );
    }
    
    return RefreshIndicator(
      onRefresh: _loadBookings,
      child: ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      itemCount: bookings.length,
      itemBuilder: (context, index) {
        final b = bookings[index];
        return Card(
          color: AppColors.putih,
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(b.jasaTitle, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    ),
                    Text(b.status.toUpperCase(), style: TextStyle(color: _getStatusColor(b.status), fontWeight: FontWeight.bold, fontSize: 12)),
                  ],
                ),
                const SizedBox(height: 8),
                Text('Pemesan: ${b.customerName}', style: const TextStyle(color: AppColors.abuText)),
                Text('Tanggal: ${b.createdAt.toLocal().toString().split(' ')[0]}', style: const TextStyle(color: AppColors.abuText)),
                const SizedBox(height: 8),
                Text(formatRupiah(b.price), style: const TextStyle(color: AppColors.hijauSukses, fontWeight: FontWeight.bold, fontSize: 16)),
                if (b.selectedOptions.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.biruMuda.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Opsi / Add-on yang dipilih klien:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: AppColors.biruNavy)),
                        const SizedBox(height: 4),
                        ...b.selectedOptions.map((opt) => Text('• $opt', style: const TextStyle(fontSize: 11, color: AppColors.biruNavy))),
                      ],
                    ),
                  ),
                ],
                if (b.notes != null && b.notes!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text('Catatan Klien: ${b.notes}', style: const TextStyle(fontStyle: FontStyle.italic)),
                ],
                const SizedBox(height: 12),
                
                // ACTION BUTTONS: MENUNGGU
                if (isMenunggu)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton(
                        onPressed: () => _showConfirmationDialog(b.id, 'Tolak Booking', 'Yakin ingin menolak booking ini?', 'rejected'),
                        style: OutlinedButton.styleFrom(foregroundColor: AppColors.merahError),
                        child: const Text('Tolak'),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: () => _showConfirmationDialog(b.id, 'Terima Booking', 'Yakin ingin menerima booking ini?', 'accepted'),
                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.biruNavy),
                        child: const Text('Terima', style: TextStyle(color: AppColors.putih)),
                      ),
                    ],
                  ),

                // ACTION BUTTONS: AKTIF (Termasuk Chat Klien & Batalkan jika tidak cocok di lapangan)
                if (isAktif)
                  Column(
                    children: [
                      const Divider(),
                      Row(
                        children: [
                          // Tombol Chat Klien
                          OutlinedButton.icon(
                            onPressed: () => _openChatWithCustomer(b),
                            icon: const Icon(Icons.chat_outlined, size: 16, color: AppColors.biruNavy),
                            label: const Text('Chat Klien', style: TextStyle(color: AppColors.biruNavy, fontSize: 12)),
                            style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
                          ),
                          const Spacer(),
                          // Tombol Batalkan jika tidak sesuai lapangan
                          TextButton(
                            onPressed: () => _showCancelActiveOrderDialog(b),
                            child: const Text('Batalkan (Tidak Sesuai)', style: TextStyle(color: AppColors.merahError, fontSize: 12)),
                          ),
                          const SizedBox(width: 4),
                          // Tombol Selesaikan Pekerjaan
                          ElevatedButton(
                            onPressed: () => _showConfirmationDialog(b.id, 'Selesaikan Booking', 'Tandai booking ini sebagai selesai?', 'completed'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.kuningLogo,
                              visualDensity: VisualDensity.compact,
                            ),
                            child: const Text('Selesaikan', style: TextStyle(color: AppColors.biruNavy, fontWeight: FontWeight.bold, fontSize: 12)),
                          ),
                        ],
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

  Color _getStatusColor(String status) {
    switch (status) {
      case 'pending': return Colors.orange;
      case 'accepted':
      case 'in_progress': return AppColors.biruNavy;
      case 'completed': return AppColors.hijauSukses;
      case 'rejected':
      case 'cancelled': return AppColors.merahError;
      default: return AppColors.abuText;
    }
  }
}
