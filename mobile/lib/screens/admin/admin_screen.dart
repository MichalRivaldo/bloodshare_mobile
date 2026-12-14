import 'package:flutter/material.dart';
import '../../core/api_client.dart';
import '../../core/theme.dart';
import '../../widgets/blood_badge.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  Map<String, dynamic>? _stats;
  List<Map<String, dynamic>> _users = [];
  List<Map<String, dynamic>> _requests = [];
  List<Map<String, dynamic>> _events = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadAll();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final results = await Future.wait([
        ApiClient.instance.getStats(),
        ApiClient.instance.getAdminUsers(),
        ApiClient.instance.getAdminRequests(),
        ApiClient.instance.getEvents(params: {'limit': 50}),
      ]);

      final statsBody  = results[0].data as Map<String, dynamic>;
      final usersBody  = results[1].data as Map<String, dynamic>;
      final reqsBody   = results[2].data as Map<String, dynamic>;
      final eventsBody = results[3].data as Map<String, dynamic>;

      if (!mounted) return;
      setState(() {
        _stats    = statsBody['success'] == true ? statsBody['data'] as Map<String, dynamic> : null;
        _users    = usersBody['success'] == true ? List<Map<String, dynamic>>.from(usersBody['data']['users'] as List) : [];
        _requests = reqsBody['success'] == true ? List<Map<String, dynamic>>.from(reqsBody['data']['requests'] as List) : [];
        _events   = eventsBody['success'] == true ? List<Map<String, dynamic>>.from(eventsBody['data']['events'] as List) : [];
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  Future<void> _toggleUserStatus(int userId, bool newStatus) async {
    try {
      final res = await ApiClient.instance.setAdminUserStatus(userId, newStatus);
      final body = res.data as Map<String, dynamic>;
      if (!mounted) return;
      if (res.statusCode == 200 && body['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(body['message'] ?? 'Status user diperbarui'),
            backgroundColor: Colors.green,
          ),
        );
        _loadAll();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(body['message'] ?? 'Gagal memperbarui user'),
            backgroundColor: AppTheme.error,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: AppTheme.error),
      );
    }
  }

  Future<void> _deleteRequest(int requestId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Permintaan?'),
        content: const Text('Permintaan yang dianggap spam/bermasalah akan dihapus permanen.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    try {
      final res = await ApiClient.instance.deleteAdminRequest(requestId);
      final body = res.data as Map<String, dynamic>;
      if (!mounted) return;
      if (res.statusCode == 200 && body['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Permintaan dihapus'), backgroundColor: Colors.green),
        );
        _loadAll();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(body['message'] ?? 'Gagal menghapus'), backgroundColor: AppTheme.error),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: AppTheme.error),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Panel Admin'),
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: Colors.white,
          tabs: const [
            Tab(icon: Icon(Icons.bar_chart), text: 'Statistik'),
            Tab(icon: Icon(Icons.people), text: 'User'),
            Tab(icon: Icon(Icons.bloodtype), text: 'Permintaan'),
            Tab(icon: Icon(Icons.event), text: 'Event'),
          ],
        ),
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
                      ElevatedButton(onPressed: _loadAll, child: const Text('Coba Lagi')),
                    ],
                  ),
                )
              : TabBarView(
                  controller: _tabController,
                  children: [
                    _buildStatsTab(),
                    _buildUsersTab(),
                    _buildRequestsTab(),
                    _buildEventsTab(),
                  ],
                ),
    );
  }

  Widget _buildStatsTab() {
    final s = _stats ?? {};
    final rawDistribusi = s['distribusi_golongan'] ?? s['distribusi_golongan_darah'];
    final List<Map<String, dynamic>> distribusi = [];
    if (rawDistribusi is List) {
      for (final item in rawDistribusi) {
        if (item is Map) {
          distribusi.add(Map<String, dynamic>.from(item));
        }
      }
    } else if (rawDistribusi is Map) {
      rawDistribusi.forEach((key, value) {
        distribusi.add({'golongan_darah': key.toString(), 'jumlah': value});
      });
    }

    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.5,
            children: [
              _statCard('Total User', '${s['total_users'] ?? 0}', Icons.people, Colors.blue),
              _statCard('Donor Aktif', '${s['total_donor_aktif'] ?? 0}', Icons.favorite, Colors.red),
              _statCard('Total Permintaan', '${s['total_permintaan'] ?? 0}', Icons.list_alt, Colors.orange),
              _statCard('Terpenuhi', '${s['permintaan_terpenuhi'] ?? 0}', Icons.check_circle, Colors.green),
            ],
          ),
          const SizedBox(height: 20),
          const Text(
            'Distribusi Golongan Darah',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: distribusi.map((d) {
                final item = d as Map<String, dynamic>;
                return ListTile(
                  leading: BloodBadge(golongan: '${item['golongan_darah'] ?? '-'}', size: 38),
                  title: Text('Golongan ${item['golongan_darah'] ?? '-'}'),
                  trailing: Text(
                    '${item['jumlah'] ?? 0} orang',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statCard(String label, String val, IconData icon, Color color) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(icon, color: color, size: 28),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(val, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                Text(label, style: const TextStyle(fontSize: 12, color: Colors.black54)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUsersTab() {
    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: _users.length,
        itemBuilder: (context, index) {
          final u = _users[index];
          final id = u['id'] as int;
          final isActive = (u['is_active'] ?? 1) == 1;
          final role = u['role'] as String? ?? 'user';

          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: BloodBadge(
                golongan: '${u['golongan_darah'] ?? '-'}${u['rhesus'] ?? ''}',
                size: 40,
              ),
              title: Text(
                '${u['nama_lengkap'] ?? '-'} ${role == 'admin' ? '(Admin)' : ''}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text('${u['email']}\nStatus: ${isActive ? 'Aktif' : 'Diblokir'}'),
              isThreeLine: true,
              trailing: role == 'admin'
                  ? null
                  : TextButton(
                      onPressed: () => _toggleUserStatus(id, !isActive),
                      style: TextButton.styleFrom(
                        foregroundColor: isActive ? AppTheme.error : Colors.green,
                      ),
                      child: Text(isActive ? 'Blokir' : 'Aktifkan'),
                    ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildRequestsTab() {
    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: _requests.length,
        itemBuilder: (context, index) {
          final r = _requests[index];
          final id = r['id'] as int;

          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: BloodBadge(
                golongan: '${r['golongan_darah']}${r['rhesus']}',
                size: 40,
              ),
              title: Text(r['nama_pasien'] ?? '-', style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(
                '${r['nama_rs']} (${r['kota']})\nOleh: ${r['requester_nama']} • ${r['status']}',
              ),
              isThreeLine: true,
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline, color: AppTheme.error),
                tooltip: 'Hapus Permintaan',
                onPressed: () => _deleteRequest(id),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _deleteEvent(int eventId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Event?'),
        content: const Text('Event donor yang bermasalah akan dihapus permanen.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    try {
      final res = await ApiClient.instance.deleteAdminEvent(eventId);
      final body = res.data as Map<String, dynamic>;
      if (!mounted) return;
      if (res.statusCode == 200 && body['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Event dihapus'), backgroundColor: Colors.green),
        );
        _loadAll();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(body['message'] ?? 'Gagal menghapus'), backgroundColor: AppTheme.error),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: AppTheme.error),
      );
    }
  }

  Widget _buildEventsTab() {
    return RefreshIndicator(
      onRefresh: _loadAll,
      child: _events.isEmpty
          ? const Center(child: Text('Belum ada acara donor.'))
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: _events.length,
              itemBuilder: (context, index) {
                final e = _events[index];
                final id = e['id'] as int;
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: Color(0xFFFFEBEE),
                      child: Icon(Icons.event, color: AppTheme.primary),
                    ),
                    title: Text(e['judul'] ?? '-', style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(
                      '${e['nama_lokasi']} (${e['kota']})\nPeserta: ${e['jumlah_peserta'] ?? 0} / ${e['kuota'] ?? 0}',
                    ),
                    isThreeLine: true,
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline, color: AppTheme.error),
                      tooltip: 'Hapus Event',
                      onPressed: () => _deleteEvent(id),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
