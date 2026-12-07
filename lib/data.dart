// Model data dan pengambilan data dari database (Supabase).
import 'dart:convert';
import 'dart:io';

import 'config.dart';

class Titik {
  final DateTime waktu;
  final double arus;
  final double tegangan;
  final double daya;
  final String status; // 'normal', 'anomali', atau 'belajar'
  final double? skor; // makin negatif = makin tidak biasa; kosong saat 'belajar'

  const Titik({
    required this.waktu,
    required this.arus,
    required this.tegangan,
    required this.daya,
    required this.status,
    required this.skor,
  });

  factory Titik.fromJson(Map<String, dynamic> j) => Titik(
    waktu: DateTime.parse(j['created_at'] as String).toLocal(),
    arus: (j['arus_a'] as num).toDouble(),
    tegangan: (j['tegangan_v'] as num).toDouble(),
    daya: (j['daya_w'] as num).toDouble(),
    status: j['status'] as String,
    skor: (j['skor'] as num?)?.toDouble(),
  );
}

class HasilData {
  final bool ada; // ID terdaftar di database?
  final String? jenis; // 'wokwi' atau 'real'
  final String? nama;
  final double? umurDetik; // umur pembacaan terakhir menurut jam server
  final List<Titik> baris; // urut lama -> baru

  const HasilData({
    required this.ada,
    required this.jenis,
    required this.nama,
    required this.umurDetik,
    required this.baris,
  });

  bool get online => umurDetik != null && umurDetik! <= batasOnlineDetik;

  factory HasilData.fromJson(Map<String, dynamic> j) => HasilData(
    ada: j['ada'] == true,
    jenis: j['jenis'] as String?,
    nama: j['nama'] as String?,
    umurDetik: (j['umur_detik'] as num?)?.toDouble(),
    baris: ((j['baris'] as List?) ?? const [])
        .map((e) => Titik.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}

/// Memanggil fungsi `ambil_data` di Supabase: mencocokkan ID dan mengambil pembacaan terbaru.
Future<HasilData> ambilData(String id, {int limit = 60}) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
  try {
    final req = await client.postUrl(Uri.parse('$supabaseUrl/rest/v1/rpc/ambil_data'));
    req.headers.set('apikey', supabaseKey);
    if (supabaseKey.startsWith('eyJ')) {
      req.headers.set('Authorization', 'Bearer $supabaseKey'); // kunci format JWT lama
    }
    req.headers.contentType = ContentType.json;
    req.add(utf8.encode(jsonEncode({'p_device_id': id, 'p_limit': limit})));
    final res = await req.close().timeout(const Duration(seconds: 6));
    final body = await res.transform(utf8.decoder).join().timeout(const Duration(seconds: 6));
    if (res.statusCode != 200) {
      throw HttpException('HTTP ${res.statusCode}: $body');
    }
    return HasilData.fromJson(jsonDecode(body) as Map<String, dynamic>);
  } finally {
    client.close(force: true);
  }
}