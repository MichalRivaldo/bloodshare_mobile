import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../providers/donation_provider.dart';
import '../../widgets/blood_badge.dart';

class DonationHistoryScreen extends StatefulWidget {
  const DonationHistoryScreen({super.key});

  @override
  State<DonationHistoryScreen> createState() => _DonationHistoryScreenState();
}

class _DonationHistoryScreenState extends State<DonationHistoryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final prov = context.read<DonationProvider>();
      prov.fetchEligibility();
      prov.fetchHistory();
    });
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<DonationProvider>();
    final elig = prov.eligibility;

    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat Donor Darah')),
      body: RefreshIndicator(
        onRefresh: () async {
          await Future.wait([
            prov.fetchEligibility(),
            prov.fetchHistory(),
          ]);
        },
        child: prov.isLoading && prov.history.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Info Eligibility
                  Card(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    color: (elig?.isEligible ?? true) ? Colors.green[50] : Colors.orange[50],
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Icon(
                            (elig?.isEligible ?? true) ? Icons.verified : Icons.hourglass_bottom,
                            color: (elig?.isEligible ?? true) ? Colors.green : Colors.orange,
                            size: 36,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  (elig?.isEligible ?? true)
                                      ? 'Status: Layak Donor'
                                      : 'Status: Jeda Pemulihan',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  (elig?.isEligible ?? true)
                                      ? 'Anda dapat mendonorkan darah kapan saja.'
                                      : 'Sisa ${elig?.daysRemaining ?? 0} hari lagi (Eligible: ${elig?.nextEligibleAt ?? '-'})',
                                  style: const TextStyle(fontSize: 13),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Catatan Donasi Anda',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  if (prov.history.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(
                          child: Text(
                            'Belum ada riwayat donor darah tercatat.',
                            style: TextStyle(color: Colors.grey),
                          ),
                        ),
                      ),
                    )
                  else
                    ...prov.history.map((item) {
                      final gol = item['golongan_darah'] as String? ?? '-';
                      final tgl = (item['tanggal_donor'] as String? ?? '-').split('T').first;
                      final lokasi = item['lokasi'] as String? ?? 'Lokasi tidak tercatat';
                      final kota = item['kota'] as String? ?? '';
                      final kantong = item['jumlah_kantong'] ?? 1;

                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: BloodBadge(golongan: gol, size: 44),
                          title: Text(lokasi, style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text('$tgl ${kota.isNotEmpty ? "• $kota" : ""}'),
                          trailing: Text(
                            '$kantong Ktg',
                            style: const TextStyle(
                              color: AppTheme.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      );
                    }),
                ],
              ),
      ),
    );
  }
}
