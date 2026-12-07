// Tampilan monitoring modern (dipakai halaman Real dan Simulasi).
import 'dart:async';

import 'package:flutter/material.dart';

import 'data.dart';
import 'tampilan.dart';

class MonitorView extends StatefulWidget {
  final String deviceId;
  const MonitorView({super.key, required this.deviceId});

  @override
  State<MonitorView> createState() => _MonitorViewState();
}

class _MonitorViewState extends State<MonitorView> {
  HasilData? _hasil;
  bool _gagal = false;
  bool _busy = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _tick();
    _timer = Timer.periodic(const Duration(seconds: 2), (_) => _tick());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _tick() async {
    if (_busy) return;
    _busy = true;
    try {
      final h = await ambilData(widget.deviceId);
      if (!mounted) return;
      setState(() {
        _hasil = h;
        _gagal = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _gagal = true);
    } finally {
      _busy = false;
    }
  }

  List<String> _rekomendasi(Titik? last, bool offline, bool tidakAda) {
    if (_gagal) {
      return [
        'Periksa koneksi internet HP.',
        'Data lama tidak ditampilkan sebagai kondisi saat ini.',
      ];
    }
    if (tidakAda) {
      return ['Periksa penulisan ID perangkat, lalu hubungkan ulang.'];
    }
    if (offline) {
      return [
        'Periksa apakah perangkat menyala dan terhubung ke Wi-Fi (atau simulasi Wokwi berjalan).',
        'Pastikan backend Python sedang berjalan.',
        'Data lama tidak ditampilkan sebagai kondisi saat ini.',
      ];
    }
    if (last != null && last.status == 'belajar') {
      return ['Biarkan perangkat menyala beberapa menit agar sistem mengenali kebiasaannya.'];
    }
    if (last != null && last.status == 'anomali') {
      return [
        'Cek apakah ada perangkat elektronik berdaya besar yang baru dinyalakan.',
        'Bandingkan dengan riwayat pembacaan di bawah.',
        'Jika ragu, minta teknisi memeriksa. Jangan membuka panel listrik sendiri.',
      ];
    }
    return [
      'Pola konsumsi listrik berjalan stabil dan belum ada anomali.',
      'Catat jam pemakaian perangkat besar untuk dibandingkan dengan grafik.',
    ];
  }

  Color _warnaStatus(String s) => s == 'anomali' ? kWarn : (s == 'belajar' ? kBelajar : kOk);
  Color _bgStatus(String s) => s == 'anomali' ? kWarnBg : (s == 'belajar' ? kBelajarBg : kOkBg);

  Widget _barisTabel(Titik d) {
    final sColor = _warnaStatus(d.status);
    final sBg = _bgStatus(d.status);
    final labelStatus = d.status.isEmpty ? '-' : d.status[0].toUpperCase() + d.status.substring(1);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: kGaris, width: 0.6)),
      ),
      child: Row(
        children: [
          Expanded(flex: 13, child: Text(jam(d.waktu), style: mono(11, kTeks))),
          Expanded(flex: 10, child: Text(d.arus.toStringAsFixed(2), style: mono(11, kTeks))),
          Expanded(flex: 10, child: Text(d.tegangan.toStringAsFixed(2), style: mono(11, kTeks))),
          Expanded(flex: 10, child: Text(d.daya.toStringAsFixed(2), style: mono(11, kTeks))),
          Expanded(
            flex: 10,
            child: Text(d.skor == null ? '–' : d.skor!.toStringAsFixed(2), style: mono(11, kRedup)),
          ),
          Expanded(
            flex: 14,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(color: sBg, borderRadius: BorderRadius.circular(6)),
                child: Text(
                  labelStatus,
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: sColor),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final h = _hasil;
    final data = h?.baris ?? const <Titik>[];
    final last = data.isEmpty ? null : data.last;
    final memuat = h == null && !_gagal;
    final tidakAda = h != null && !h.ada;
    final offline = _gagal || h == null || !h.online;

    // Status koneksi
    String teksKoneksi;
    Color warnaKoneksi = kIdle;
    Color bgKoneksi = kIdleBg;
    if (_gagal) {
      teksKoneksi = 'Database tidak terjangkau';
      warnaKoneksi = kWarn;
      bgKoneksi = kWarnBg;
    } else if (memuat) {
      teksKoneksi = 'Menghubungkan…';
    } else if (tidakAda) {
      teksKoneksi = 'ID tidak terdaftar';
      warnaKoneksi = kWarn;
      bgKoneksi = kWarnBg;
    } else if (offline) {
      teksKoneksi = 'Perangkat offline';
    } else {
      teksKoneksi = 'Perangkat online';
      warnaKoneksi = kOk;
      bgKoneksi = kOkBg;
    }
    final nama = h?.nama;
    final labelKoneksi = (nama != null && nama.isNotEmpty) ? '$teksKoneksi · $nama' : teksKoneksi;

    // Kartu hasil AI
    String aiLabel = 'Menunggu data…';
    String aiDesc = '';
    Color aiWarna = kTeks;
    Color aiBg = kPanel;
    Color aiGaris = kGaris;
    IconData aiIkon = Icons.hourglass_empty_rounded;
    double aiLebar = 1;

    if (_gagal) {
      aiLabel = 'Database Tidak Terjangkau';
      aiDesc = 'Periksa koneksi internet Anda. Status ini bukan berarti normal.';
      aiWarna = kWarn;
      aiIkon = Icons.cloud_off_rounded;
    } else if (memuat) {
      aiLabel = 'Memuat Data…';
      aiDesc = 'Mengambil pembacaan terbaru dari server.';
    } else if (tidakAda) {
      aiLabel = 'ID Tidak Terdaftar';
      aiDesc = 'ID perangkat ini belum terdaftar di database.';
      aiWarna = kWarn;
      aiIkon = Icons.error_outline_rounded;
    } else if (offline) {
      aiLabel = 'Data Tidak Tersedia';
      aiDesc = data.isNotEmpty
          ? 'Tidak ada data baru masuk. Periksa koneksi alat.'
          : 'Menunggu data pertama dikirim oleh perangkat.';
      aiIkon = Icons.wifi_off_rounded;
    } else if (last != null) {
      aiLebar = 1.5;
      if (last.status == 'anomali') {
        aiLabel = 'Anomali Terdeteksi';
        aiDesc = 'Pola arus/daya berbeda dari kebiasaan normal. Segera periksa beban listrik.';
        aiWarna = kWarn;
        aiBg = kWarnBg;
        aiGaris = kWarn.withValues(alpha: 0.5);
        aiIkon = Icons.warning_amber_rounded;
      } else if (last.status == 'belajar') {
        aiLabel = 'AI Sedang Belajar…';
        aiDesc = 'Mengumpulkan data awal untuk mengenali kebiasaan perangkat ini.';
        aiWarna = kBelajar;
        aiBg = kBelajarBg;
        aiGaris = kBelajar.withValues(alpha: 0.5);
        aiIkon = Icons.psychology_rounded;
      } else {
        aiLabel = 'Konsumsi Normal';
        aiDesc = 'Pola penggunaan listrik sesuai dengan kebiasaan normal.';
        aiWarna = kOk;
        aiBg = kAksenMuda;
        aiGaris = kOk.withValues(alpha: 0.45);
        aiIkon = Icons.verified_rounded;
      }
    }

    final dataTabel = data.length > 10 ? data.sublist(data.length - 10) : data;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Pill Status Koneksi
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: bgKoneksi,
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: warnaKoneksi.withValues(alpha: 0.25)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: warnaKoneksi, shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  labelKoneksi,
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: warnaKoneksi),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Kartu Utama Hasil Analisis AI
        Kartu(
          warna: aiBg,
          garis: aiGaris,
          lebarGaris: aiLebar,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.8),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(aiIkon, size: 26, color: aiWarna),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'HASIL ANALISIS AI',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                        color: kRedup,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      aiLabel,
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: aiWarna),
                    ),
                    if (aiDesc.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(aiDesc, style: const TextStyle(fontSize: 12.5, color: kTeks, height: 1.4)),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 3 Kartu Nilai Sensor (Arus, Tegangan, Daya)
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            KartuNilai(
              judul: 'Arus',
              nilai: last == null ? '–' : last.arus.toStringAsFixed(2),
              satuan: 'A',
              ikon: Icons.electric_bolt_rounded,
              warnaIkon: kTombol,
            ),
            const SizedBox(width: 8),
            KartuNilai(
              judul: 'Tegangan',
              nilai: last == null ? '–' : last.tegangan.toStringAsFixed(2),
              satuan: 'V',
              ikon: Icons.speed_rounded,
              warnaIkon: const Color(0xFF0D9488),
            ),
            const SizedBox(width: 8),
            KartuNilai(
              judul: 'Daya',
              nilai: last == null ? '–' : last.daya.toStringAsFixed(2),
              satuan: 'W',
              ikon: Icons.power_rounded,
              warnaIkon: const Color(0xFF16A34A),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Kartu Grafik Arus Real-Time
        Kartu(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Grafik Arus (60 Data Terakhir)',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: kTeks),
                  ),
                  Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(color: kWarn, shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 4),
                      const Text('Anomali', style: TextStyle(fontSize: 11, color: kRedup)),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 210,
                width: double.infinity,
                child: CustomPaint(painter: ChartPainter(List<Titik>.of(data))),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Kartu Rekomendasi Tindakan
        Kartu(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.lightbulb_outline_rounded, size: 18, color: kTombol),
                  SizedBox(width: 8),
                  Text(
                    'Rekomendasi Sistem',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: kTeks),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              for (final t in _rekomendasi(last, offline, tidakAda))
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('•  ', style: TextStyle(fontWeight: FontWeight.bold, color: kTombol)),
                      Expanded(
                        child: Text(t, style: const TextStyle(fontSize: 13, color: kTeks, height: 1.4)),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Kartu Tabel Riwayat Pembacaan
        Kartu(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.history_rounded, size: 18, color: kTombol),
                  SizedBox(width: 8),
                  Text(
                    'Riwayat Pembacaan (10 Terakhir)',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: kTeks),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 6),
                decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: kGaris, width: 1.2)),
                ),
                child: Row(
                  children: [
                    Expanded(flex: 13, child: Text('Waktu', style: mono(11, kRedup, tebal: true))),
                    Expanded(flex: 10, child: Text('Arus', style: mono(11, kRedup, tebal: true))),
                    Expanded(flex: 10, child: Text('Teg.', style: mono(11, kRedup, tebal: true))),
                    Expanded(flex: 10, child: Text('Daya', style: mono(11, kRedup, tebal: true))),
                    Expanded(flex: 10, child: Text('Skor', style: mono(11, kRedup, tebal: true))),
                    Expanded(flex: 14, child: Text('Status', style: mono(11, kRedup, tebal: true))),
                  ],
                ),
              ),
              if (dataTabel.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Center(
                    child: Text('Belum ada riwayat pembacaan.', style: TextStyle(fontSize: 12.5, color: kRedup)),
                  ),
                )
              else
                for (final d in dataTabel.reversed) _barisTabel(d),
            ],
          ),
        ),
      ],
    );
  }
}