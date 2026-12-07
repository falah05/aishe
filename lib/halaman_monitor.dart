// Halaman 2 (Monitoring Real, input ID alat) dan Halaman 3 (Monitoring Simulasi, ID tetap + link Wokwi).
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'config.dart';
import 'data.dart';
import 'monitor_view.dart';
import 'tampilan.dart';

class HalamanReal extends StatefulWidget {
  const HalamanReal({super.key});

  @override
  State<HalamanReal> createState() => _HalamanRealState();
}

class _HalamanRealState extends State<HalamanReal> {
  final TextEditingController _ctrl = TextEditingController();
  String? _idAktif;
  String? _error;
  bool _cek = false;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _muat() async {
    final p = await SharedPreferences.getInstance();
    final id = p.getString('id_real');
    if (!mounted || id == null || id.isEmpty) return;
    _ctrl.text = id;
    setState(() => _idAktif = id);
  }

  Future<void> _hubungkan() async {
    final id = _ctrl.text.trim().toUpperCase();
    if (id.isEmpty) {
      setState(() => _error = 'Masukkan ID alat terlebih dahulu.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _cek = true;
      _error = null;
    });
    try {
      final h = await ambilData(id, limit: 1);
      if (!mounted) return;
      if (!h.ada) {
        setState(() {
          _cek = false;
          _error = 'ID tidak ditemukan. Periksa tulisan ID pada alat.';
        });
        return;
      }
      if (h.jenis != 'real') {
        setState(() {
          _cek = false;
          _error = 'ID ini bukan perangkat nyata. Gunakan menu Monitoring Simulasi.';
        });
        return;
      }
      final p = await SharedPreferences.getInstance();
      await p.setString('id_real', id);
      if (!mounted) return;
      setState(() {
        _cek = false;
        _idAktif = id;
        _ctrl.text = id;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _cek = false;
        _error = 'Tidak bisa menghubungi database. Periksa koneksi internet.';
      });
    }
  }

  Future<void> _ganti() async {
    final p = await SharedPreferences.getInstance();
    await p.remove('id_real');
    if (!mounted) return;
    setState(() {
      _idAktif = null;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final id = _idAktif;
    return Scaffold(
      appBar: AppBar(title: const Text('Monitoring Real')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          child: id == null ? _formId() : _pantau(id),
        ),
      ),
    );
  }

  Widget _formId() {
    return Kartu(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: kAksenMuda,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.qr_code_scanner_rounded, color: kTombol, size: 22),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Hubungkan Perangkat',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kTeks),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Masukkan ID yang tertulis pada perangkat atau panduan, contoh: SHE-7K2M9Q4X. '
                'Tunggu proses verifikasi oleh sistem',
            style: TextStyle(fontSize: 13, color: kRedup, height: 1.45),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _ctrl,
            textCapitalization: TextCapitalization.characters,
            autocorrect: false,
            style: mono(15, kTeks, tebal: true),
            onSubmitted: (_) => _hubungkan(),
            decoration: InputDecoration(
              hintText: 'SHE-XXXXXXXX',
              hintStyle: mono(14, kRedup.withValues(alpha: 0.6)),
              prefixIcon: const Icon(Icons.memory_rounded, color: kTombol, size: 20),
              filled: true,
              fillColor: kBg,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: kGaris),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: kTombol, width: 1.5),
              ),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: kWarnBg,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error_outline_rounded, size: 16, color: kWarn),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(_error!, style: const TextStyle(fontSize: 12.5, color: kWarn)),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: FilledButton.icon(
              onPressed: _cek ? null : _hubungkan,
              icon: _cek
                  ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
              )
                  : const Icon(Icons.link_rounded, size: 18),
              style: FilledButton.styleFrom(
                backgroundColor: kTombol,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              label: Text(
                _cek ? 'Memeriksa ID…' : 'Hubungkan Perangkat',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _pantau(String id) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Kartu(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              const Icon(Icons.memory_rounded, size: 18, color: kTombol),
              const SizedBox(width: 8),
              Expanded(
                child: Text('ID: $id', style: mono(13, kTeks, tebal: true)),
              ),
              TextButton.icon(
                onPressed: _ganti,
                icon: const Icon(Icons.swap_horiz_rounded, size: 16),
                label: const Text('Ganti ID', style: TextStyle(fontWeight: FontWeight.w600)),
                style: TextButton.styleFrom(
                  foregroundColor: kTombol,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  backgroundColor: kAksenMuda,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        MonitorView(key: ValueKey(id), deviceId: id),
      ],
    );
  }
}

class HalamanSimulasi extends StatelessWidget {
  const HalamanSimulasi({super.key});

  Future<void> _buka(BuildContext context) async {
    var berhasil = false;
    try {
      berhasil = await launchUrl(Uri.parse(linkWokwi), mode: LaunchMode.externalApplication);
    } catch (_) {
      berhasil = false;
    }
    if (!berhasil && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak bisa membuka browser. Salin link lalu buka manual.')),
      );
    }
  }

  Future<void> _salin(BuildContext context) async {
    await Clipboard.setData(const ClipboardData(text: linkWokwi));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Link Wokwi berhasil disalin.'),
          backgroundColor: kTombol,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Monitoring Simulasi')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Kartu(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: kAksenMuda,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.play_circle_outline_rounded, color: kTombol, size: 20),
                        ),
                        const SizedBox(width: 10),
                        const Text(
                          'Panduan Simulator Wokwi',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: kTeks),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      '1. Buka link simulator Wokwi di bawah.\n'
                          '2. Tekan tombol Play hijau untuk memulai.\n'
                          '3. Geser potensiometer kiri (arus) & kanan (tegangan).\n'
                          '4. Data akan tampil otomatis di bawah dalam beberapa detik.',
                      style: TextStyle(fontSize: 13, color: kTeks, height: 1.5),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: kBg,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: kGaris),
                      ),
                      child: const SelectableText(
                        linkWokwi,
                        style: TextStyle(fontSize: 12, color: kTombol, fontWeight: FontWeight.w500),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () => _buka(context),
                            icon: const Icon(Icons.open_in_new_rounded, size: 16),
                            style: FilledButton.styleFrom(
                              backgroundColor: kTombol,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            label: const Text('Buka Wokwi'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _salin(context),
                            icon: const Icon(Icons.copy_rounded, size: 16),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: kTombol,
                              side: const BorderSide(color: kTombol),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            label: const Text('Salin Link'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const MonitorView(deviceId: idWokwi),
            ],
          ),
        ),
      ),
    );
  }
}