class AppConstants {
  AppConstants._();

  static const List<String> serviceCategories = [
    'Tugas & Akademik',
    'Desain & Multimedia',
    'Teknologi & IT',
    'Penulisan & Konten',
    'Jasa Rumah Tangga',
    'Les & Bimbingan',
    'Lainnya',
  ];

  static const List<String> filterCategories = [
    'Semua',
    ...serviceCategories,
  ];
}
