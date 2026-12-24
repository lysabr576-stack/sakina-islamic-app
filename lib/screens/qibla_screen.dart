import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart' hide Text;
import 'package:sakina/l10n/lang.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:sakina/app_colors.dart';
import 'package:sakina/services/prayer_service.dart';
import 'package:sakina/widgets/adhkar_background.dart';
import 'package:sensors_plus/sensors_plus.dart';

/// بوصلة القبلة: تحسب اتجاه الكعبة من موقعك وتدوّر القرص حسب حسّاسات الهاتف.
class QiblaScreen extends StatefulWidget {
  /// true فقط عندما يكون التبويب ظاهراً، فلا تعمل الحسّاسات في الخلفية.
  final bool active;

  const QiblaScreen({super.key, required this.active});

  @override
  State<QiblaScreen> createState() => _QiblaScreenState();
}

class _QiblaScreenState extends State<QiblaScreen> {
  static const double _kaabaLat = 21.422487;
  static const double _kaabaLng = 39.826206;
  static const double _alignedTolerance = 3.0;

  double? _lat;
  double? _lng;
  String _city = '';
  bool _fromGps = false;
  bool _loadingLocation = true;

  double _qibla = 0;
  double _distanceKm = 0;

  StreamSubscription<AccelerometerEvent>? _accSub;
  StreamSubscription<MagnetometerEvent>? _magSub;
  Timer? _sensorTimeout;

  double _ax = 0, _ay = 0, _az = 0;
  double _mx = 0, _my = 0, _mz = 0;
  bool _hasAcc = false;
  bool _hasMag = false;
  bool _gotHeading = false;
  bool _noSensor = false;
  bool _fieldUnstable = false;
  bool _wasAligned = false;
  double _heading = 0;
  final ValueNotifier<double> _headingN = ValueNotifier<double>(0);
  DateTime _lastUi = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  void initState() {
    super.initState();
    _loadLocation();
    if (widget.active) _startSensors();
  }

  @override
  void didUpdateWidget(covariant QiblaScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) {
      _startSensors();
    } else if (!widget.active && oldWidget.active) {
      _stopSensors();
    }
  }

  @override
  void dispose() {
    _stopSensors();
    _headingN.dispose();
    super.dispose();
  }

  Future<void> _loadLocation() async {
    setState(() => _loadingLocation = true);
    final loc = await PrayerService.instance.resolveLocation();
    if (!mounted) return;
    setState(() {
      _lat = loc.lat;
      _lng = loc.lng;
      _city = loc.city;
      _fromGps = loc.fromGps;
      _qibla = _bearingToKaaba(loc.lat, loc.lng);
      _distanceKm = _distanceToKaabaKm(loc.lat, loc.lng);
      _loadingLocation = false;
    });
  }

  static double _rad(double d) => d * math.pi / 180;

  static double _bearingToKaaba(double lat, double lng) {
    final p1 = _rad(lat);
    final p2 = _rad(_kaabaLat);
    final dl = _rad(_kaabaLng - lng);
    final y = math.sin(dl);
    final x = math.cos(p1) * math.tan(p2) - math.sin(p1) * math.cos(dl);
    final deg = math.atan2(y, x) * 180 / math.pi;
    return (deg + 360) % 360;
  }

  static double _distanceToKaabaKm(double lat, double lng) {
    const r = 6371.0;
    final dLat = _rad(_kaabaLat - lat);
    final dLng = _rad(_kaabaLng - lng);
    final a = math.pow(math.sin(dLat / 2), 2) +
        math.cos(_rad(lat)) *
            math.cos(_rad(_kaabaLat)) *
            math.pow(math.sin(dLng / 2), 2);
    return 2 * r * math.asin(math.sqrt(a.toDouble()));
  }

  static double _angleDiff(double a, double b) =>
      ((a - b + 540) % 360) - 180;

  // ───────────────────────── الحسّاسات ─────────────────────────

  void _startSensors() {
    if (_accSub != null || _magSub != null) return;
    _hasAcc = false;
    _hasMag = false;
    _noSensor = false;
    _sensorTimeout = Timer(const Duration(seconds: 4), () {
      if (mounted && !_gotHeading) setState(() => _noSensor = true);
    });
    try {
      _accSub = accelerometerEventStream(
        samplingPeriod: SensorInterval.uiInterval,
      ).listen(_onAcc, onError: (_) {});
      _magSub = magnetometerEventStream(
        samplingPeriod: SensorInterval.uiInterval,
      ).listen(_onMag, onError: (_) {});
    } catch (_) {
      setState(() => _noSensor = true);
    }
  }

  void _stopSensors() {
    _accSub?.cancel();
    _magSub?.cancel();
    _sensorTimeout?.cancel();
    _accSub = null;
    _magSub = null;
    _sensorTimeout = null;
  }

  void _onAcc(AccelerometerEvent e) {
    if (!_hasAcc) {
      _ax = e.x;
      _ay = e.y;
      _az = e.z;
      _hasAcc = true;
    } else {
      _ax += 0.15 * (e.x - _ax);
      _ay += 0.15 * (e.y - _ay);
      _az += 0.15 * (e.z - _az);
    }
  }

  void _onMag(MagnetometerEvent e) {
    if (!_hasMag) {
      _mx = e.x;
      _my = e.y;
      _mz = e.z;
      _hasMag = true;
    } else {
      _mx += 0.2 * (e.x - _mx);
      _my += 0.2 * (e.y - _my);
      _mz += 0.2 * (e.z - _mz);
    }
    if (!_hasAcc) return;

    final an = math.sqrt(_ax * _ax + _ay * _ay + _az * _az);
    if (an < 1e-6) return;
    final axn = _ax / an, ayn = _ay / an, azn = _az / an;

    // H = المجال المغناطيسي × الجاذبية (نفس معادلة getRotationMatrix في أندرويد)
    var hx = _my * azn - _mz * ayn;
    var hy = _mz * axn - _mx * azn;
    var hz = _mx * ayn - _my * axn;
    final hn = math.sqrt(hx * hx + hy * hy + hz * hz);
    if (hn < 1e-6) return;
    hx /= hn;
    hy /= hn;
    hz /= hn;
    final my2 = azn * hx - axn * hz; // M = A × H
    var deg = math.atan2(hy, my2) * 180 / math.pi;
    deg = (deg + 360) % 360;

    final field = math.sqrt(_mx * _mx + _my * _my + _mz * _mz);
    final unstable = field < 20 || field > 70;

    if (!_gotHeading) {
      _heading = deg;
      _gotHeading = true;
      _noSensor = false;
      if (mounted) setState(() {});
    } else {
      _heading = (_heading + _angleDiff(deg, _heading) * 0.25 + 360) % 360;
    }

    final aligned = _lat != null &&
        _angleDiff(_qibla, _heading).abs() <= _alignedTolerance;
    if (aligned && !_wasAligned) HapticFeedback.mediumImpact();
    _wasAligned = aligned;

    // نحدّث الواجهة بمعدل محدود وفقط الجزء المتأثر (القرص والنص).
    final now = DateTime.now();
    if (now.difference(_lastUi).inMilliseconds >= 33) {
      _lastUi = now;
      _headingN.value = _heading;
    }
    if (mounted && unstable != _fieldUnstable) {
      setState(() => _fieldUnstable = unstable);
    }
  }

  // ───────────────────────── الواجهة ─────────────────────────

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: AppLang.dir,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: AdhkarBackground(
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              child: Column(
                children: [
                  Text(
                    'اتجاه القبلة',
                    style: GoogleFonts.cairo(
                      color: AppColors.goldLight,
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  _locationChip(),
                  const SizedBox(height: 22),
                  ValueListenableBuilder<double>(
                    valueListenable: _headingN,
                    builder: (_, heading, __) {
                      final diff = _angleDiff(_qibla, heading);
                      final aligned =
                          _gotHeading && diff.abs() <= _alignedTolerance;
                      return Column(
                        children: [
                          _compass(aligned, heading),
                          const SizedBox(height: 18),
                          _statusText(diff, aligned),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: _infoTile(
                          Icons.explore_rounded,
                          'زاوية القبلة',
                          _lat == null ? '—' : '${_qibla.toStringAsFixed(1)}°',
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _infoTile(
                          Icons.straighten_rounded,
                          'المسافة إلى الكعبة',
                          _lat == null
                              ? '—'
                              : '${_distanceKm.round().toString()} كم',
                        ),
                      ),
                    ],
                  ),
                  if (_gotHeading) ...[
                    const SizedBox(height: 14),
                    _notice(
                      Icons.phone_android_rounded,
                      'ضع الهاتف أفقياً على سطح مستوٍ بعيداً عن المعادن '
                      'والأجهزة الكهربائية للحصول على أدق قراءة.',
                    ),
                  ],
                  if (_fieldUnstable && _gotHeading) ...[
                    const SizedBox(height: 14),
                    _notice(
                      Icons.warning_amber_rounded,
                      'المجال المغناطيسي مضطرب. ابتعد عن المعادن والمغناطيس، '
                      'وحرّك الهاتف على شكل رقم 8 لمعايرته.',
                    ),
                  ],
                  if (!_fromGps && !_loadingLocation) ...[
                    const SizedBox(height: 14),
                    _notice(
                      Icons.location_off_rounded,
                      'تعذّر تحديد موقعك فاستُخدم موقع افتراضي. '
                      'فعّل خدمة الموقع ثم اضغط تحديث لنتيجة دقيقة.',
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _locationChip() {
    return InkWell(
      onTap: _loadingLocation ? null : _loadLocation,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.goldBorder),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.location_on_rounded,
                color: AppColors.goldLight, size: 18),
            const SizedBox(width: 6),
            Text(
              _loadingLocation ? 'جارٍ تحديد الموقع...' : _city,
              style: GoogleFonts.cairo(
                color: AppColors.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 8),
            _loadingLocation
                ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.goldLight,
                    ),
                  )
                : const Icon(Icons.refresh_rounded,
                    color: AppColors.textSecondary, size: 18),
          ],
        ),
      ),
    );
  }

  Widget _compass(bool aligned, double heading) {
    return LayoutBuilder(
      builder: (context, c) {
        final size = math.min(c.maxWidth, 340.0);
        return SizedBox(
          width: size,
          height: size + 20,
          child: Stack(
            alignment: Alignment.topCenter,
            children: [
              Positioned(
                top: 20,
                child: RepaintBoundary(
                  child: Transform.rotate(
                    angle: -heading * math.pi / 180,
                    child: CustomPaint(
                      size: Size.square(size),
                      painter: _DialPainter(qibla: _qibla, aligned: aligned),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 20 + size / 2 - 7,
                child: Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: aligned ? const Color(0xFF4CAF7A) : AppColors.goldLight,
                    border: Border.all(color: AppColors.background, width: 2),
                  ),
                ),
              ),
              // مؤشر اتجاه الهاتف (ثابت في الأعلى)
              Positioned(
                top: 0,
                child: Icon(
                  Icons.arrow_drop_down_rounded,
                  size: 52,
                  color: aligned ? const Color(0xFF4CAF7A) : AppColors.goldLight,
                ),
              ),
              if (_loadingLocation)
                const Positioned.fill(
                  child: Center(
                    child: CircularProgressIndicator(
                      color: AppColors.goldLight,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _statusText(double diff, bool aligned) {
    String text;
    Color color = AppColors.textPrimary;
    if (_loadingLocation) {
      text = 'جارٍ تحديد الموقع...';
    } else if (_noSensor && !_gotHeading) {
      text = 'لا يتوفر حسّاس البوصلة في هذا الجهاز.\n'
          'القبلة ${_qibla.toStringAsFixed(0)}° من الشمال (باتجاه عقارب الساعة).';
    } else if (!_gotHeading) {
      text = 'جارٍ قراءة البوصلة...';
    } else if (aligned) {
      text = 'أنت الآن في اتجاه القبلة ✓';
      color = const Color(0xFF4CAF7A);
    } else {
      final side = diff > 0 ? 'يميناً' : 'يساراً';
      text = 'در $side ${diff.abs().round()}°';
    }
    return Text(
      text,
      textAlign: TextAlign.center,
      style: GoogleFonts.cairo(
        color: color,
        fontSize: aligned ? 22 : 20,
        fontWeight: FontWeight.w800,
        height: 1.5,
      ),
    );
  }

  Widget _infoTile(IconData icon, String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.goldBorder),
      ),
      child: Column(
        children: [
          Icon(icon, color: AppColors.goldLight, size: 24),
          const SizedBox(height: 6),
          Text(
            value,
            style: GoogleFonts.cairo(
              color: AppColors.textPrimary,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            label,
            textAlign: TextAlign.center,
            style: GoogleFonts.cairo(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _notice(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF3A2E0E).withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.goldBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.goldLight, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.cairo(
                color: AppColors.textPrimary,
                fontSize: 12.5,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// قرص البوصلة: يدور كاملاً، وعليه علامة القبلة والكعبة.
class _DialPainter extends CustomPainter {
  final double qibla;
  final bool aligned;

  static final Map<String, TextPainter> _labelCache = {};

  static TextPainter _label(String text, bool north) {
    return _labelCache.putIfAbsent('$text$north', () {
      return TextPainter(
        text: TextSpan(
          text: text,
          style: GoogleFonts.cairo(
            color: north ? const Color(0xFFE5554F) : AppColors.textPrimary,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: AppLang.dir,
      )..layout();
    });
  }

  _DialPainter({required this.qibla, required this.aligned});

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final r = size.width / 2;
    final accent = aligned ? const Color(0xFF4CAF7A) : AppColors.goldLight;

    canvas.drawCircle(
      center,
      r,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xFF154737), Color(0xFF0A241C)],
        ).createShader(Rect.fromCircle(center: center, radius: r)),
    );
    canvas.drawCircle(
      center,
      r - 1.5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = accent.withValues(alpha: 0.9),
    );
    canvas.drawCircle(
      center,
      r * 0.60,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = AppColors.goldBorder,
    );

    // التدريجات كل 5 درجات
    for (var i = 0; i < 72; i++) {
      final deg = i * 5.0;
      final major = i % 6 == 0;
      final len = major ? 14.0 : 7.0;
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(deg * math.pi / 180);
      canvas.drawLine(
        Offset(0, -(r - 12)),
        Offset(0, -(r - 12 - len)),
        Paint()
          ..strokeWidth = major ? 2.2 : 1.2
          ..strokeCap = StrokeCap.round
          ..color = (i == 0)
              ? const Color(0xFFE5554F)
              : (major ? AppColors.goldLight : AppColors.textSecondary),
      );
      canvas.restore();
    }

    // الجهات الأربع
    const labels = <(double, String)>[
      (0.0, 'شمال'),
      (90.0, 'شرق'),
      (180.0, 'جنوب'),
      (270.0, 'غرب'),
    ];
    for (final (deg, text) in labels) {
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(deg * math.pi / 180);
      canvas.translate(0, -(r - 44));
      final tp = _label(text, deg == 0);
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    }

    // خط القبلة + مثلث على الحافة + الكعبة
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(qibla * math.pi / 180);

    canvas.drawLine(
      Offset.zero,
      Offset(0, -r * 0.60 + 16),
      Paint()
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..color = accent.withValues(alpha: 0.85),
    );

    final tri = Path()
      ..moveTo(0, -(r - 3))
      ..lineTo(-9, -(r + 11))
      ..lineTo(9, -(r + 11))
      ..close();
    canvas.drawPath(tri, Paint()..color = accent);

    // الكعبة
    canvas.translate(0, -r * 0.60);
    final kaaba = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-15, -15, 30, 30),
      const Radius.circular(5),
    );
    canvas.drawRRect(kaaba, Paint()..color = const Color(0xFF111111));
    canvas.drawRRect(
      kaaba,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = accent,
    );
    canvas.drawRect(
      const Rect.fromLTWH(-15, -8, 30, 5),
      Paint()..color = accent,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _DialPainter old) =>
      old.qibla != qibla || old.aligned != aligned;
}
