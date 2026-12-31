import 'package:material_ui/material_ui.dart';

import 'screens/dashboard_screen.dart';
import 'theme/app_colors.dart';

void main() {
  runApp(const JustRunnApp());
}

class JustRunnApp extends StatelessWidget {
  const JustRunnApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'JUSTRUNN',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: AppColors.background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          brightness: Brightness.dark,
        ),
      ),
      home: const DashboardScreen(),
    );
  }
}