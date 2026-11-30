import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme.dart';
import '../../models/blood_request_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/blood_request_provider.dart';
import '../../widgets/blood_badge.dart';
import '../../widgets/urgency_badge.dart';

class RequestDetailScreen extends StatefulWidget {
  final int requestId;

  const RequestDetailScreen({super.key, required this.requestId});

  @override
  State<RequestDetailScreen> createState() => _RequestDetailScreenState();
}

class _RequestDetailScreenState extends State<RequestDetailScreen> {
  BloodRequestModel? _request;
  List<Map<String, dynamic>> _responses = [];
  List<Map<String, dynamic>> _matches = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadDetail();
  }

  Future<void> _loadDetail() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    final prov = context.read<BloodRequestProvider>();
    final currentUserId = context.read<AuthProvider>().user?.id;
    final req = await prov.getDetail(widget.requestId);

    if (!mounted) return;
    if (req == null) {
      setState(() {
        _request = null;
        _isLoading = false;
        _error = 'Gagal memuat detail permintaan';
      });
      return;
    }

    final responses = await prov.getResponses(widget.requestId);
    List<Map<String, dynamic>> matches = [];
    if (req.requesterId == currentUserId && req.isAktif) {
      matches = await prov.getMatches(widget.requestId);
    }

    if (!mounted) return;
    setState(() {
      _request = req;
      _responses = responses;
      _matches = matches;
      _isLoading = false;
    });
  }

  Future<void> _launchWhatsApp(String? phone, String message) async {
    if (phone == null || phone.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nomor telepon tidak tersedia')),
      );
      return;
    }
    var cleaned = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (cleaned.startsWith('0')) {
      cleaned = '62${cleaned.substring(1)}';
    }
    final uri = Uri.parse(
      'https://wa.me/$cleaned?text=${Uri.encodeComponent(message)}',
    );
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak dapat membuka WhatsApp')),
      );
    }
  }

  Future<void> _updateResponseStatus(int responseId, String status) async {
    final ok = await context
        .read<BloodRequestProvider>()
        .updateResponseStatus(responseId, status);
    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Status respon diperbarui menjadi "$status"'),
          backgroundColor: Colors.green,
        ),
      );
      _loadDetail();
    } else {
      final err = context.read<BloodRequestProvider>().errorMessage;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(err ?? 'Gagal memperbarui status'),
          backgroundColor: AppTheme.error,
        ),
      );
    }
  }

  void _showRespondDialog() {
    final pesanController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Bantu Permintaan Darah'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Tuliskan pesan atau konfirmasi ketersediaan Anda untuk pemohon:',
              style: TextStyle(fontSize: 13, color: Colors.black87),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: pesanController,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'contoh: Saya bersedia donor, bisa datang besok jam 10 pagi.',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final success = await context.read<BloodRequestProvider>().respondToRequest(
                    widget.requestId,
                    pesan: pesanController.text.trim(),
                  );
              if (!mounted) return;
              if (success) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Respon Anda berhasil dikirim! Pemohon akan menghubungi Anda.'),
                    backgroundColor: Colors.green,
                  ),
                );
                _loadDetail();
              } else {
                final err = context.read<BloodRequestProvider>().errorMessage;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(err ?? 'Gagal mengirim respon'),
                    backgroundColor: AppTheme.error,
                  ),
                );
              }
            },
            child: const Text('Kirim Bantuan'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = context.watch<AuthProvider>().user?.id;
    final isOwner = _request != null && _request!.requesterId == currentUserId;
    final myResponse = (!isOwner && _responses.isNotEmpty) ? _responses.first : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Permintaan'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(_error!),
                      const SizedBox(height: 12),
                      ElevatedButton(onPressed: _loadDetail, child: const Text('Coba Lagi')),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadDetail,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Card Utama: Golongan + Pasien + Urgensi
                        Card(
                          elevation: 3,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                          child: Padding(
                            padding: const EdgeInsets.all(20.0),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    BloodBadge(golongan: _request!.golonganLabel, size: 64),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            _request!.namaPasien,
                                            style: const TextStyle(
                                              fontSize: 20,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          UrgencyBadge(urgensi: _request!.urgensi),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const Divider(height: 32),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                                  children: [
                                    _infoColumn('Jumlah Kantong', '${_request!.jumlahKantong} Kantong'),
                                    _infoColumn('Dibutuhkan Pada', _request!.tanggalDibutuhkan),
                                    _infoColumn('Status', _request!.status.toUpperCase()),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Card Info Lokasi RS
                        Card(
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Row(
                                  children: [
                                    Icon(Icons.local_hospital, color: AppTheme.primary, size: 20),
                                    SizedBox(width: 8),
                                    Text(
                                      'Lokasi Rumah Sakit / Klinik',
                                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _request!.namaRs,
                                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                                ),
                                if (_request!.alamatRs != null) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    _request!.alamatRs!,
                                    style: const TextStyle(color: Colors.black54, fontSize: 13),
                                  ),
                                ],
                                const SizedBox(height: 4),
                                Text(
                                  'Kota: ${_request!.kota}',
                                  style: const TextStyle(color: Colors.black54, fontSize: 13),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Card Info Kontak Pemohon
                        Card(
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Row(
                                  children: [
                                    Icon(Icons.contact_phone, color: AppTheme.primary, size: 20),
                                    SizedBox(width: 8),
                                    Text(
                                      'Informasi Pemohon',
                                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text('Nama: ${_request!.requesterNama ?? '-'}'),
                                const SizedBox(height: 4),
                                Text('No. HP / WA: ${_request!.requesterTelepon ?? '-'}'),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Keterangan / Catatan Tambahan
                        if (_request!.keterangan != null && _request!.keterangan!.isNotEmpty) ...[
                          Card(
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            child: Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Catatan Tambahan',
                                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    _request!.keterangan!,
                                    style: const TextStyle(color: Colors.black87, fontSize: 14),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],

                        // ── Bagian Pemilik: Daftar Responden & Rekomendasi ──
                        if (isOwner) ...[
                          const SizedBox(height: 8),
                          const Text(
                            'Daftar Responden',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          if (_responses.isEmpty)
                            const Card(
                              child: Padding(
                                padding: EdgeInsets.all(16),
                                child: Text('Belum ada pendonor yang merespon.'),
                              ),
                            )
                          else
                            ..._responses.map((resp) {
                              final status = resp['status'] as String? ?? 'menunggu';
                              final respId = resp['id'] as int;
                              final donorNama = resp['donor_nama'] as String? ?? 'Pendonor';
                              final donorTelp = resp['donor_telepon'] as String?;
                              final pesan = resp['pesan'] as String?;

                              return Card(
                                margin: const EdgeInsets.only(bottom: 10),
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            donorNama,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 15,
                                            ),
                                          ),
                                          Chip(
                                            label: Text(
                                              status.toUpperCase(),
                                              style: const TextStyle(fontSize: 11),
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (pesan != null && pesan.isNotEmpty) ...[
                                        const SizedBox(height: 4),
                                        Text('"$pesan"', style: const TextStyle(color: Colors.black87)),
                                      ],
                                      const SizedBox(height: 10),
                                      if (status == 'menunggu')
                                        Row(
                                          children: [
                                            Expanded(
                                              child: ElevatedButton(
                                                onPressed: () => _updateResponseStatus(respId, 'dikonfirmasi'),
                                                style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                                                child: const Text('Terima'),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: OutlinedButton(
                                                onPressed: () => _updateResponseStatus(respId, 'dibatalkan'),
                                                child: const Text('Tolak'),
                                              ),
                                            ),
                                          ],
                                        )
                                      else if (status == 'dikonfirmasi')
                                        Row(
                                          children: [
                                            Expanded(
                                              child: ElevatedButton.icon(
                                                onPressed: () => _launchWhatsApp(
                                                  donorTelp,
                                                  'Halo $donorNama, terima kasih telah bersedia membantu donor darah untuk ${_request!.namaPasien} di ${_request!.namaRs}.',
                                                ),
                                                icon: const Icon(Icons.chat, size: 18),
                                                label: const Text('WhatsApp'),
                                                style: ElevatedButton.styleFrom(backgroundColor: Colors.teal),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: ElevatedButton(
                                                onPressed: () => _updateResponseStatus(respId, 'selesai'),
                                                child: const Text('Selesai'),
                                              ),
                                            ),
                                          ],
                                        ),
                                    ],
                                  ),
                                ),
                              );
                            }),

                          const SizedBox(height: 16),
                          const Text(
                            'Rekomendasi Pendonor Cocok',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          if (_matches.isEmpty)
                            const Card(
                              child: Padding(
                                padding: EdgeInsets.all(16),
                                child: Text('Belum ada pendonor yang cocok di kota ini.'),
                              ),
                            )
                          else
                            ..._matches.take(5).map((m) {
                              final nama = m['nama_lengkap'] as String? ?? '-';
                              final gol = '${m['golongan_darah']}${m['rhesus']}';
                              final telp = m['no_telepon'] as String?;
                              final skor = m['skor'] ?? 0;

                              return Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                child: ListTile(
                                  leading: BloodBadge(golongan: gol, size: 42),
                                  title: Text(nama, style: const TextStyle(fontWeight: FontWeight.bold)),
                                  subtitle: Text('Kota: ${m['kota'] ?? '-'} • Skor: $skor'),
                                  trailing: IconButton(
                                    icon: const Icon(Icons.chat, color: Colors.teal),
                                    tooltip: 'Hubungi via WhatsApp',
                                    onPressed: () => _launchWhatsApp(
                                      telp,
                                      'Halo $nama, kami membutuhkan donor darah ${_request!.golonganLabel} di ${_request!.namaRs} (${_request!.kota}). Apakah Anda bersedia membantu?',
                                    ),
                                  ),
                                ),
                              );
                            }),
                        ] else ...[
                          // ── Bagian Non-Pemilik ──
                          if (myResponse != null) ...[
                            Card(
                              color: Colors.blue[50],
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    Text(
                                      'Status Respon Anda: ${(myResponse['status'] as String).toUpperCase()}',
                                      style: const TextStyle(fontWeight: FontWeight.bold),
                                    ),
                                    if (myResponse['status'] == 'dikonfirmasi') ...[
                                      const SizedBox(height: 12),
                                      ElevatedButton.icon(
                                        onPressed: () => _launchWhatsApp(
                                          _request!.requesterTelepon,
                                          'Halo ${_request!.requesterNama ?? ''}, saya pendonor yang sudah dikonfirmasi untuk ${_request!.namaPasien}.',
                                        ),
                                        icon: const Icon(Icons.chat),
                                        label: const Text('Hubungi Pemohon via WhatsApp'),
                                        style: ElevatedButton.styleFrom(backgroundColor: Colors.teal),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ] else if (_request!.isAktif) ...[
                            ElevatedButton.icon(
                              onPressed: _showRespondDialog,
                              icon: const Icon(Icons.volunteer_activism),
                              label: const Text(
                                'SAYA BISA BANTU',
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                              ),
                              style: ElevatedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 16),
                                backgroundColor: AppTheme.primary,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ],
                    ),
                  ),
                ),
    );
  }

  Widget _infoColumn(String label, String value) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: Colors.grey),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}
