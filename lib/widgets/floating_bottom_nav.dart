import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Bottom bar berbentuk pil yang melayang.
/// index 0 = Home/Feed, 1 = Lari (tengah), 2 = Komunitas
class FloatingBottomNav extends StatelessWidget {
  const FloatingBottomNav({
    super.key,
    required this.currentIndex,
    required this.onItemSelected,
  });

  final int currentIndex;
  final ValueChanged<int> onItemSelected;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(32, 0, 32, 16),
        child: Container(
          height: 68,
          decoration: BoxDecoration(
            color: AppColors.bottomBar,
            borderRadius: BorderRadius.circular(40),
            boxShadow: const [
              BoxShadow(
                color: Colors.black38,
                blurRadius: 16,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _NavIcon(
                icon: Icons.home_rounded,
                isSelected: currentIndex == 0,
                onTap: () => onItemSelected(0),
              ),
              // Tombol lari di tengah (aksen oranye)
              Material(
                color: AppColors.primary,
                shape: const CircleBorder(),
                elevation: 4,
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => onItemSelected(1),
                  child: const SizedBox(
                    width: 52,
                    height: 52,
                    child: Icon(
                      Icons.directions_run,
                      color: AppColors.textPrimary,
                      size: 30,
                    ),
                  ),
                ),
              ),
              _NavIcon(
                icon: Icons.groups_rounded,
                isSelected: currentIndex == 2,
                onTap: () => onItemSelected(2),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavIcon extends StatelessWidget {
  const _NavIcon({
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onTap,
      iconSize: 30,
      icon: Icon(
        icon,
        color: isSelected ? AppColors.primary : AppColors.textSecondary,
      ),
    );
  }
}