import 'dart:async';

import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

enum RunState { idle, running, paused }

enum _GpsProblem { serviceOff, denied, deniedForever, other }

String _formatDuration(int totalSeconds) {
  final h = totalSeconds ~/ 3600;
  final m = (totalSeconds % 3600) ~/ 60;
  final s = totalSeconds % 60;
  final mm = m.toString().padLeft(2, '0');
  final ss = s.toString().padLeft(2, '0');
  return h > 0 ? '$h:$mm:$ss' : '$mm:$ss';
}

String _formatPace(double meters, int seconds) {
  final km = meters / 1000;
  if (km < 0.01 || seconds == 0) return '--:--';
  final paceSeconds = (seconds / km).round();
  if (paceSeconds > 99 * 60) return '--:--';
  final m = paceSeconds ~/ 60;
  final s = paceSeconds % 60;
  return '$m:${s.toString().padLeft(2, '0')}';
}

String _formatKm(double meters) => (meters / 1000).toStringAsFixed(2);

class RecordScreen extends StatefulWidget {
  const RecordScreen({super.key});

  @override
  State<RecordScreen> createState() => _RecordScreenState();
}

class _RecordScreenState extends State<RecordScreen> {
  // Titik tengah sementara (Jakarta) sebelum GPS pertama didapat
  static const LatLng _defaultCenter = LatLng(-6.2088, 106.8456);

  final MapController _mapController = MapController();
  bool _mapReady = false;

  StreamSubscription<Position>? _positionSub;
  Timer? _timer;

  RunState _state = RunState.idle;
  _GpsProblem? _problem;
  bool _checkingGps = true;

  LatLng? _current;
  LatLng? _lastRecorded;
  final List<LatLng> _route = [];
  double _distanceMeters = 0;
  int _seconds = 0;

  bool get _gpsReady => !_checkingGps && _problem == null;

  @override
  void initState() {
    super.initState();
    _initGps();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _positionSub?.cancel();
    _mapController.dispose();
    super.dispose();
  }

  // ===================== GPS & PERMISSION =====================

  Future<void> _initGps() async {
    setState(() {
      _checkingGps = true;
      _problem = null;
    });
    await _positionSub?.cancel();
    _positionSub = null;

    try {
      final serviceOn = await Geolocator.isLocationServiceEnabled();
      if (!serviceOn) {
        _fail(_GpsProblem.serviceOff);
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever) {
        _fail(_GpsProblem.deniedForever);
        return;
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.unableToDetermine) {
        _fail(_GpsProblem.denied);
        return;
      }
    } catch (_) {
      _fail(_GpsProblem.other);
      return;
    }

    if (!mounted) return;
    setState(() => _checkingGps = false);
    _startListening();

    // Ambil posisi pertama supaya kamera langsung pindah ke lokasi pengguna
    try {
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );
      if (!mounted) return;
      final point = LatLng(p.latitude, p.longitude);
      setState(() => _current = point);
      _moveCamera(point);
    } catch (_) {
      // Tidak fatal: stream posisi akan mengisi lokasi begitu sinyal didapat
    }
  }

  void _fail(_GpsProblem problem) {
    if (!mounted) return;
    setState(() {
      _problem = problem;
      _checkingGps = false;
    });
  }

  void _startListening() {
    const settings = LocationSettings(
      accuracy: LocationAccuracy.best,
      distanceFilter: 5, // update tiap bergerak minimal 5 meter
    );
    _positionSub = Geolocator.getPositionStream(locationSettings: settings)
        .listen(_onPosition, onError: (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Sinyal GPS bermasalah. Pastikan GPS tetap aktif.'),
            backgroundColor: AppColors.bottomBar,
          ),
        );
    });
  }

  void _onPosition(Position p) {
    final point = LatLng(p.latitude, p.longitude);
    final isRecording = _state == RunState.running;

    setState(() {
      _current = point;
      // Abaikan titik dengan akurasi buruk agar jarak tidak "melompat"
      if (isRecording && p.accuracy <= 30) {
        final last = _lastRecorded;
        if (last != null) {
          _distanceMeters += Geolocator.distanceBetween(
            last.latitude,
            last.longitude,
            point.latitude,
            point.longitude,
          );
        }
        _route.add(point);
        _lastRecorded = point;
      }
    });

    if (isRecording) _moveCamera(point);
  }

  void _moveCamera(LatLng point) {
    if (!_mapReady) return;
    final zoom = _mapController.camera.zoom;
    _mapController.move(point, zoom < 16 ? 17 : zoom);
  }

  Future<void> _onGpsActionPressed() async {
    switch (_problem) {
      case _GpsProblem.serviceOff:
        await Geolocator.openLocationSettings();
      case _GpsProblem.deniedForever:
        await Geolocator.openAppSettings();
      default:
        break;
    }
    // Setelah kembali dari pengaturan (atau untuk "coba lagi"), cek ulang
    if (mounted) _initGps();
  }

  // ===================== KONTROL LARI =====================

  void _startRun() {
    if (!_gpsReady) return;
    setState(() {
      _state = RunState.running;
      _seconds = 0;
      _distanceMeters = 0;
      _route.clear();
      _lastRecorded = _current;
      if (_current != null) _route.add(_current!);
    });
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_state == RunState.running && mounted) {
        setState(() => _seconds++);
      }
    });
  }

  void _togglePause() {
    setState(() {
      if (_state == RunState.running) {
        _state = RunState.paused;
      } else {
        _state = RunState.running;
        _lastRecorded = _current; // titik awal baru setelah jeda
      }
    });
  }

  Future<void> _finishRun() async {
    _timer?.cancel();
    final meters = _distanceMeters;
    final seconds = _seconds;
    setState(() => _state = RunState.idle);

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.cardBorder, width: 3),
        ),
        title: const Text(
          'LARI SELESAI!',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _SummaryRow(label: 'Jarak', value: '${_formatKm(meters)} km'),
            _SummaryRow(label: 'Waktu', value: _formatDuration(seconds)),
            _SummaryRow(
              label: 'Pace',
              value: '${_formatPace(meters, seconds)} /km',
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'TUTUP',
              style: TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );

    if (!mounted) return;
    Navigator.pop(context); // kembali ke Dashboard
  }

  // ===================== TAMPILAN =====================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'REKAM LARI',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            letterSpacing: 1,
          ),
        ),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final panelHeight = constraints.maxHeight * 0.35;
          return Stack(
            children: [
              // Peta ~65%, sedikit masuk ke bawah panel agar sudut panel terlihat
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                bottom: panelHeight - 24,
                child: _buildMap(),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: panelHeight,
                child: _buildPanel(),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildMap() {
    return Stack(
      children: [
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: _current ?? _defaultCenter,
            initialZoom: 15,
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
            ),
            onMapReady: () {
              _mapReady = true;
              if (_current != null) _moveCamera(_current!);
            },
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              // Ganti jika applicationId di android/app/build.gradle berbeda
              userAgentPackageName: 'com.example.justrunn',
            ),
            if (_route.length >= 2)
              PolylineLayer(
                polylines: [
                  Polyline(
                    points: List<LatLng>.of(_route), // salinan agar ter-update
                    strokeWidth: 5,
                    color: AppColors.primary,
                  ),
                ],
              ),
            if (_current != null)
              MarkerLayer(
                markers: [
                  Marker(
                    point: _current!,
                    width: 28,
                    height: 28,
                    child: const _LocationDot(),
                  ),
                ],
              ),
          ],
        ),
        // Atribusi OpenStreetMap (wajib sesuai aturan OSM)
        Positioned(
          left: 8,
          bottom: 30,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.white70,
              borderRadius: BorderRadius.circular(4),
            ),
            child: const Text(
              '© OpenStreetMap contributors',
              style: TextStyle(fontSize: 10, color: Colors.black87),
            ),
          ),
        ),
        // Tombol pusatkan ke lokasi saya
        Positioned(
          right: 12,
          bottom: 34,
          child: Material(
            color: AppColors.surface,
            elevation: 3,
            shape: const CircleBorder(
              side: BorderSide(color: AppColors.cardBorder, width: 2),
            ),
            child: IconButton(
              icon: const Icon(Icons.my_location, color: AppColors.textPrimary),
              onPressed: _current == null ? null : () => _moveCamera(_current!),
            ),
          ),
        ),
        ..._buildMapOverlays(),
      ],
    );
  }

  List<Widget> _buildMapOverlays() {
    if (_checkingGps) {
      return [const _StatusChip(text: 'Memeriksa GPS...')];
    }
    if (_problem != null) {
      return [_buildProblemCard(_problem!)];
    }
    if (_current == null) {
      return [const _StatusChip(text: 'Mencari sinyal GPS...')];
    }
    return [];
  }

  Widget _buildProblemCard(_GpsProblem problem) {
    late final String message;
    late final String buttonText;
    switch (problem) {
      case _GpsProblem.serviceOff:
        message = 'GPS di HP kamu sedang mati. Nyalakan GPS untuk merekam lari.';
        buttonText = 'BUKA PENGATURAN GPS';
      case _GpsProblem.denied:
        message = 'Izin lokasi belum diberikan. Aplikasi butuh izin ini untuk '
            'melacak rute lari.';
        buttonText = 'BERI IZIN';
      case _GpsProblem.deniedForever:
        message = 'Izin lokasi ditolak permanen. Aktifkan manual lewat '
            'Pengaturan aplikasi.';
        buttonText = 'BUKA PENGATURAN APLIKASI';
      case _GpsProblem.other:
        message = 'Lokasi tidak bisa diakses. Coba lagi sebentar.';
        buttonText = 'COBA LAGI';
    }

    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 24),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.cardBorder, width: 3),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.location_off,
                size: 36, color: AppColors.secondary),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 14,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: _onGpsActionPressed,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.textPrimary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                buttonText,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPanel() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: AppColors.cardBorder, width: 3),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Expanded(
                  child: _Metric(
                    value: _formatKm(_distanceMeters),
                    label: 'JARAK (KM)',
                  ),
                ),
                Expanded(
                  child: _Metric(
                    value: _formatDuration(_seconds),
                    label: 'WAKTU',
                  ),
                ),
                Expanded(
                  child: _Metric(
                    value: _formatPace(_distanceMeters, _seconds),
                    label: 'PACE (/KM)',
                  ),
                ),
              ],
            ),
            _buildControls(),
          ],
        ),
      ),
    );
  }

  Widget _buildControls() {
    if (_state == RunState.idle) {
      return SizedBox(
        width: double.infinity,
        height: 52,
        child: ElevatedButton(
          onPressed: _gpsReady ? _startRun : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: AppColors.textPrimary,
            disabledBackgroundColor: AppColors.cardBorder,
            disabledForegroundColor: AppColors.textSecondary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: const Text(
            'MULAI LARI',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
            ),
          ),
        ),
      );
    }

    final isPaused = _state == RunState.paused;
    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 52,
            child: OutlinedButton(
              onPressed: _togglePause,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.textPrimary,
                side: const BorderSide(color: AppColors.primary, width: 2),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                isPaused ? 'LANJUT' : 'PAUSE',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: SizedBox(
            height: 52,
            child: ElevatedButton(
              onPressed: _finishRun,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.textPrimary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'SELESAI',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ===================== WIDGET KECIL =====================

class _Metric extends StatelessWidget {
  const _Metric({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 32,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.8,
          ),
        ),
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 15,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 12,
      left: 0,
      right: 0,
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.cardBorder, width: 2),
          ),
          child: Text(
            text,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class _LocationDot extends StatelessWidget {
  const _LocationDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.textPrimary,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.primary, width: 5),
        boxShadow: const [
          BoxShadow(color: Colors.black38, blurRadius: 6),
        ],
      ),
    );
  }
}