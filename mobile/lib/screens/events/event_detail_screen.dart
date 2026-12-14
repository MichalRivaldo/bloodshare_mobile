import 'package:flutter/material.dart';
import '../../core/api_client.dart';
import '../../core/theme.dart';

class EventDetailScreen extends StatefulWidget {
  final int eventId;

  const EventDetailScreen({super.key, required this.eventId});

  @override
  State<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends State<EventDetailScreen> {
  Map<String, dynamic>? _event;
  bool _isLoading = true;
  String? _error;
  bool _actionLoading = false;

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
    try {
      final res = await ApiClient.instance.getEventById(widget.eventId);
      final body = res.data as Map<String, dynamic>;
      if (res.statusCode == 200 && body['success'] == true) {
        setState(() {
          _event = body['data']['event'] as Map<String, dynamic>;
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = body['message'] ?? 'Event tidak ditemukan';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  Future<void> _toggleJoin(bool isCancel) async {
    setState(() => _actionLoading = true);
    try {
      final res = isCancel
          ? await ApiClient.instance.leaveEvent(widget.eventId)
          : await ApiClient.instance.joinEvent(widget.eventId);
      final body = res.data as Map<String, dynamic>;
      if (!mounted) return;
      if (res.statusCode == 200 || res.statusCode == 201) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(body['message'] ?? 'Berhasil!'),
            backgroundColor: Colors.green,
          ),
        );
        _loadDetail();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(body['message'] ?? 'Gagal memproses permintaan'),
            backgroundColor: AppTheme.error,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: AppTheme.error),
      );
    } finally {
      if (mounted) setState(() => _actionLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Acara Donor')),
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
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Card(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _event!['judul'] ?? '-',
                                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 8),
                              Chip(
                                label: Text(
                                  (_event!['status'] as String? ?? 'akan_datang')
                                      .replaceAll('_', ' ')
                                      .toUpperCase(),
                                ),
                              ),
                              const Divider(height: 24),
                              _row(Icons.location_on, '${_event!['nama_lokasi']}, ${_event!['kota']}'),
                              if (_event!['alamat'] != null && (_event!['alamat'] as String).isNotEmpty)
                                _row(Icons.map, _event!['alamat']),
                              _row(Icons.calendar_today, 'Mulai: ${_event!['tanggal_mulai']}'),
                              _row(Icons.access_time, 'Selesai: ${_event!['tanggal_selesai']}'),
                              _row(
                                Icons.people,
                                'Peserta: ${_event!['jumlah_peserta'] ?? 0} / ${_event!['kuota'] ?? 0}',
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (_event!['deskripsi'] != null && (_event!['deskripsi'] as String).isNotEmpty)
                        Card(
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Deskripsi',
                                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                ),
                                const SizedBox(height: 8),
                                Text(_event!['deskripsi']),
                              ],
                            ),
                          ),
                        ),
                      const SizedBox(height: 24),
                      if ((_event!['is_joined'] ?? 0) == 1)
                        OutlinedButton.icon(
                          onPressed: _actionLoading ? null : () => _toggleJoin(true),
                          icon: const Icon(Icons.cancel_outlined, color: AppTheme.error),
                          label: const Text(
                            'Batalkan Pendaftaran',
                            style: TextStyle(color: AppTheme.error),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: AppTheme.error),
                          ),
                        )
                      else
                        ElevatedButton.icon(
                          onPressed: _actionLoading ? null : () => _toggleJoin(false),
                          icon: const Icon(Icons.check_circle_outline),
                          label: const Text('Daftar Ikuti Acara'),
                        ),
                    ],
                  ),
                ),
    );
  }

  Widget _row(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppTheme.primary),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 14))),
        ],
      ),
    );
  }
}
