import 'package:material_ui/material_ui.dart';


import '../theme/app_colors.dart';

class ActivityFeedCard extends StatefulWidget {
  const ActivityFeedCard({
    super.key,
    required this.username,
    required this.timeAgo,
    required this.caption,
    required this.distance,
    required this.pace,
    required this.duration,
    this.initialKudos = 0,
  });

  final String username;
  final String timeAgo;
  final String caption;
  final String distance;
  final String pace;
  final String duration;
  final int initialKudos;

  @override
  State<ActivityFeedCard> createState() => _ActivityFeedCardState();
}

class _ActivityFeedCardState extends State<ActivityFeedCard> {
  late int _kudosCount;
  bool _hasGivenKudos = false;

  @override
  void initState() {
    super.initState();
    _kudosCount = widget.initialKudos;
  }

  void _toggleKudos() {
    setState(() {
      if (_hasGivenKudos) {
        _kudosCount--;
      } else {
        _kudosCount++;
      }
      _hasGivenKudos = !_hasGivenKudos;
    });
  }

  @override
  Widget build(BuildContext context) {
    final initial =
        widget.username.isNotEmpty ? widget.username[0].toUpperCase() : '?';

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.cardBorder, width: 3),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ===== Header: avatar, nama, waktu =====
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: AppColors.secondary,
                child: Text(
                  initial,
                  style: const TextStyle(
                    color: AppColors.cardBorder,
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.username,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      widget.timeAgo,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // ===== Caption =====
          Text(
            widget.caption,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 14,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          // ===== Ringkasan statistik mini =====
          Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.cardBorder,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _MiniStat(label: 'JARAK', value: widget.distance),
                _MiniStat(label: 'PACE', value: widget.pace),
                _MiniStat(label: 'WAKTU', value: widget.duration),
              ],
            ),
          ),
          const SizedBox(height: 10),
          // ===== Tombol Kudos =====
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: _toggleKudos,
              style: TextButton.styleFrom(
                foregroundColor: _hasGivenKudos
                    ? AppColors.primary
                    : AppColors.textSecondary,
                backgroundColor: AppColors.cardBorder,
                shape: const StadiumBorder(),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              ),
              icon: Icon(
                _hasGivenKudos ? Icons.thumb_up : Icons.thumb_up_outlined,
                size: 18,
              ),
              label: Text(
                '$_kudosCount Kudos',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 10,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}