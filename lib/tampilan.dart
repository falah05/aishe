// Warna, gaya, dan komponen tampilan modern (Tema Hijau & Putih).
import 'package:flutter/material.dart';

import 'data.dart';

// Palet Warna Utama: Hijau & Putih
const kBg = Color(0xFFF5F9F7);          // Putih kehijauan sangat lembut (Canvas)
const kPanel = Color(0xFFFFFFFF);       // Putih bersih (Kartu)
const kGaris = Color(0xFFE0ECE6);       // Garis tepi abu-hijau tipis
const kTeks = Color(0xFF112A22);        // Hijau-hitam pekat (Teks utama, kontras tinggi)
const kRedup = Color(0xFF5C756B);       // Abu-hijau (Teks sekunder)

// Warna Hijau Aksen & Tombol
const kAksen = Color(0xFF10B981);       // Emerald Green (Grafik & aksen aktif)
const kAksenMuda = Color(0xFFECFDF5);   // Hijau pastel lembut
const kTombol = Color(0xFF047857);      // Deep Emerald Green (Tombol utama & Header)
const kTombolGradien = Color(0xFF059669);

// Warna Status Semantik
const kOk = Color(0xFF059669);          // Hijau Normal
const kOkBg = Color(0xFFD1FAE5);
const kWarn = Color(0xFFDC2626);        // Merah Anomali
const kWarnBg = Color(0xFFFEE2E2);
const kBelajar = Color(0xFF0284C7);     // Biru AI Belajar
const kBelajarBg = Color(0xFFE0F2FE);
const kIdle = Color(0xFF64748B);        // Abu-abu Offline / Idle
const kIdleBg = Color(0xFFF1F5F9);

String jam(DateTime d, {String pemisah = ':'}) {
  String p(int n) => n.toString().padLeft(2, '0');
  return '${p(d.hour)}$pemisah${p(d.minute)}$pemisah${p(d.second)}';
}

TextStyle mono(double size, Color warna, {bool tebal = false}) => TextStyle(
  fontFamily: 'monospace',
  fontSize: size,
  color: warna,
  fontWeight: tebal ? FontWeight.bold : FontWeight.w500,
);

class Kartu extends StatelessWidget {
  final Widget child;
  final Color warna;
  final Color garis;
  final double lebarGaris;
  final EdgeInsetsGeometry padding;

  const Kartu({
    super.key,
    required this.child,
    this.warna = kPanel,
    this.garis = kGaris,
    this.lebarGaris = 1,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: warna,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: garis, width: lebarGaris),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF047857).withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}

class KartuNilai extends StatelessWidget {
  final String judul;
  final String nilai;
  final String satuan;
  final IconData ikon;
  final Color warnaIkon;

  const KartuNilai({
    super.key,
    required this.judul,
    required this.nilai,
    required this.satuan,
    this.ikon = Icons.bolt_rounded,
    this.warnaIkon = kTombol,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Kartu(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: warnaIkon.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(ikon, size: 16, color: warnaIkon),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    judul,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: kRedup),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(nilai, style: mono(20, kTeks, tebal: true)),
                  const SizedBox(width: 3),
                  Text(satuan, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: kRedup)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Grafik arus modern dengan area gradien hijau & garis bantu. Titik merah = anomali.
class ChartPainter extends CustomPainter {
  final List<Titik> data;
  const ChartPainter(this.data);

  static const int _maxPoints = 60;

  void _teks(Canvas c, String s, Offset o, {bool kanan = false}) {
    final tp = TextPainter(
      text: TextSpan(text: s, style: mono(10, kRedup)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, kanan ? Offset(o.dx - tp.width, o.dy) : o);
  }

  @override
  void paint(Canvas canvas, Size size) {
    const l = 36.0, r = 10.0, t = 10.0, b = 26.0;
    final w = size.width;
    final h = size.height;

    final pts = data.length > _maxPoints ? data.sublist(data.length - _maxPoints) : data;
    var maxY = 1.0;
    for (final p in pts) {
      if (p.arus > maxY) maxY = p.arus;
    }
    maxY *= 1.15;

    double x(int i) => pts.length > 1 ? l + i * (w - l - r) / (pts.length - 1) : l;
    double y(double v) => h - b - (v / maxY) * (h - b - t);

    // Garis grid horizontal lembut
    final gridPaint = Paint()
      ..color = kGaris
      ..strokeWidth = 1;

    for (var k = 0; k <= 2; k++) {
      final v = maxY * k / 2;
      final yy = y(v);
      canvas.drawLine(Offset(l, yy), Offset(w - r, yy), gridPaint);
      _teks(canvas, v.toStringAsFixed(1), Offset(0, yy - 6));
    }

    if (pts.isEmpty) return;

    final path = Path();
    final fillPath = Path();

    for (var i = 0; i < pts.length; i++) {
      final px = x(i);
      final py = y(pts[i].arus);
      if (i == 0) {
        path.moveTo(px, py);
        fillPath.moveTo(px, h - b);
        fillPath.lineTo(px, py);
      } else {
        path.lineTo(px, py);
        fillPath.lineTo(px, py);
      }
    }

    // Area gradien hijau di bawah garis
    if (pts.length > 1) {
      fillPath.lineTo(x(pts.length - 1), h - b);
      fillPath.close();
      final fillPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            kAksen.withValues(alpha: 0.25),
            kAksen.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromLTWH(l, t, w - l - r, h - b - t));
      canvas.drawPath(fillPath, fillPaint);
    }

    // Garis utama hijau emerald
    final garisArus = Paint()
      ..color = kTombol
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, garisArus);

    // Titik anomali (lingkaran putih dengan border merah)
    final titikAnomaliFill = Paint()..color = kWarn;
    final titikAnomaliRing = Paint()
      ..color = Colors.white
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    for (var i = 0; i < pts.length; i++) {
      if (pts[i].status == 'anomali') {
        final center = Offset(x(i), y(pts[i].arus));
        canvas.drawCircle(center, 5.0, titikAnomaliFill);
        canvas.drawCircle(center, 5.0, titikAnomaliRing);
      }
    }

    _teks(canvas, jam(pts.first.waktu), Offset(l, h - 16));
    _teks(canvas, jam(pts.last.waktu), Offset(x(pts.length - 1), h - 16), kanan: true);
  }

  @override
  bool shouldRepaint(ChartPainter old) => true;
}