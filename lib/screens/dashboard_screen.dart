import 'package:material_ui/material_ui.dart';


import '../theme/app_colors.dart';
import '../widgets/activity_feed_card.dart';
import '../widgets/floating_bottom_nav.dart';
import '../widgets/today_stats_card.dart';
import 'record_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _currentIndex = 0;

  void _showComingSoon(String feature) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('$feature segera hadir!'),
          backgroundColor: AppColors.bottomBar,
        ),
      );
  }

  void _openRecordScreen() {
  Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => const RecordScreen()),
    );
  }

  void _onNavTap(int index) {
  if (index == 0) {
    setState(() => _currentIndex = 0);
  } else if (index == 1) {
    _openRecordScreen();
  } else {
    _showComingSoon('Halaman komunitas');
  }
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      extendBody: true, // supaya konten terlihat di belakang bar melayang
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.menu, color: AppColors.textPrimary),
          onPressed: () => _showComingSoon('Menu'),
        ),
        title: const Text(
          'JUSTRUNN DASHBOARD',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 17,
            fontWeight: FontWeight.w800,
            letterSpacing: 1,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: GestureDetector(
              onTap: () => _showComingSoon('Profil'),
              child: const CircleAvatar(
                radius: 18,
                backgroundColor: AppColors.primary,
                child: Icon(Icons.person, color: AppColors.textPrimary),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        // padding bawah besar agar kartu terakhir tidak tertutup bar melayang
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
        children: [
          TodayStatsCard(
              onStartRun: _openRecordScreen,
          ),
          const SizedBox(height: 24),
          const Text(
            'FRIENDS ACTIVITY',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 12),
          const ActivityFeedCard(
            username: 'Rina Putri',
            timeAgo: '2 jam yang lalu',
            caption: 'Lari pagi keliling GBK, udara lagi enak banget!',
            distance: '5.2 km',
            pace: '5:48 /km',
            duration: '30:11',
            initialKudos: 12,
          ),
          const ActivityFeedCard(
            username: 'Budi Santoso',
            timeAgo: 'Kemarin',
            caption: 'Long run mingguan selesai. Kaki pegal tapi puas.',
            distance: '10.0 km',
            pace: '6:10 /km',
            duration: '1:01:40',
            initialKudos: 27,
          ),
          const ActivityFeedCard(
            username: 'Dewi Lestari',
            timeAgo: '2 hari yang lalu',
            caption: 'Interval training sore ini. Target PR bulan depan!',
            distance: '3.5 km',
            pace: '5:20 /km',
            duration: '18:40',
            initialKudos: 8,
          ),
        ],
      ),
      bottomNavigationBar: FloatingBottomNav(
        currentIndex: _currentIndex,
        onItemSelected: _onNavTap,
      ),
    );
  }
}