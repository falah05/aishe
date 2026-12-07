// Halaman 1: Dashboard (informasi dasar aplikasi + menuju dua fitur).
import 'package:flutter/material.dart';

import 'halaman_monitor.dart';
import 'tampilan.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  Widget _menuCard(
      BuildContext context, {
        required String judul,
        required String ket,
        required IconData ikon,
        required Widget tujuan,
        required bool utama,
      }) {
    return Material(
      color: utama ? kTombol : kPanel,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => tujuan)),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: utama ? kTombol : kGaris),
            boxShadow: [
              BoxShadow(
                color: kTombol.withValues(alpha: utama ? 0.18 : 0.05),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: utama ? Colors.white.withValues(alpha: 0.18) : kAksenMuda,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(ikon, size: 26, color: utama ? Colors.white : kTombol),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      judul,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: utama ? Colors.white : kTeks,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      ket,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: utama ? Colors.white.withValues(alpha: 0.88) : kRedup,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 16,
                color: utama ? Colors.white : kTombol,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _langkahItem(String nomor, String teks) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: kAksenMuda,
              shape: BoxShape.circle,
            ),
            child: Text(
              nomor,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: kTombol),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(teks, style: const TextStyle(fontSize: 13, color: kTeks, height: 1.4)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Hero Header Hijau Modern
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [kTombol, kTombolGradien],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: kTombol.withValues(alpha: 0.25),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.eco_rounded, color: Colors.white, size: 22),
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            'AIoT Smart Home Energy',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Colors.white70,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'AISHE',
                      style: TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Pemantauan pola konsumsi energi dan deteksi anomali berbasis AI secara real-time.',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.white.withValues(alpha: 0.9),
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),
              const Text(
                'Pilih Mode Pemantauan',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: kTeks),
              ),
              const SizedBox(height: 10),

              _menuCard(
                context,
                judul: 'Monitoring Real',
                ket: 'Pantau perangkat AISHE menggunakan ID alat terdaftar.',
                ikon: Icons.sensors_rounded,
                tujuan: const HalamanReal(),
                utama: true,
              ),
              const SizedBox(height: 12),
              _menuCard(
                context,
                judul: 'Monitoring Simulasi',
                ket: 'Uji coba melalui simulator virtual Wokwi.',
                ikon: Icons.developer_board_rounded,
                tujuan: const HalamanSimulasi(),
                utama: false,
              ),

              const SizedBox(height: 20),
              const Text(
                'Informasi Sistem',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: kTeks),
              ),
              const SizedBox(height: 10),

              Kartu(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.info_outline_rounded, size: 18, color: kTombol),
                        const SizedBox(width: 8),
                        const Text(
                          'Tentang Aplikasi',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: kTeks),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Menampilkan arus, tegangan, dan daya dari perangkat AISHE, lalu menandai pola '
                          'konsumsi tidak biasa menggunakan kecerdasan buatan. Hasil berupa indikasi awal, '
                          'bukan alat ukur listrik resmi.',
                      style: TextStyle(fontSize: 13, color: kRedup, height: 1.5),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              Kartu(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.account_tree_outlined, size: 18, color: kTombol),
                        const SizedBox(width: 8),
                        const Text(
                          'Alur Kerja Data',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: kTeks),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _langkahItem('1', 'Perangkat AISHE atau simulasi Wokwi membaca sensor.'),
                    _langkahItem('2', 'Data dikomunikasikan oleh protokol ke server.'),
                    _langkahItem('3', 'AI menilai pola data dan menyimpan datanya.'),
                    _langkahItem('4', 'Aplikasi mengambil data berdasarkan ID perangkat.'),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}