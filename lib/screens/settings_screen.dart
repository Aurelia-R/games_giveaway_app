import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
 

import '../controllers/game_controller.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _fetchedOnce = false;

  @override
  void initState() {
    super.initState();
    // Ambil zona waktu dari lokasi saat halaman dibuka pertama kali
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (_fetchedOnce) return;
      _fetchedOnce = true;
      await context.read<GameController>().refreshTimeZoneFromLocation();
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<GameController>();
    
    // commonZones left here previously; no longer used on this screen
    // final zones = controller.timeZoneId.isNotEmpty && !commonZones.contains(controller.timeZoneId)
    //     ? [controller.timeZoneId, ...commonZones]
    //     : commonZones; // kept for future use

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: ListTile(
                leading: const Icon(Icons.map_outlined),
                title: const Text('Atur Zona Manual'),
                subtitle: const Text('Pilih zona waktu dari daftar'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () async {
                  final controller = context.read<GameController>();
                  final commonZones = [
                    'UTC',
                    'Asia/Jakarta (WIB)',
                    'Asia/Makassar (WITA)',
                    'Asia/Jayapura (WIT)',
                    'Europe/London',
                    'Asia/Bangkok',
                    'Asia/Singapore',
                    'Asia/Tokyo',
                    'Australia/Sydney',
                    'Europe/Berlin',
                    'America/New_York',
                    'America/Los_Angeles',
                  ];
                  final zones = controller.timeZoneId.isNotEmpty && !commonZones.contains(controller.timeZoneId)
                      ? [controller.timeZoneId, ...commonZones]
                      : commonZones;

                  await showModalBottomSheet(
                    context: context,
                    showDragHandle: true,
                    builder: (ctx) {
                      String selected = controller.timeZoneId;
                      return Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text('Pilih Zona Waktu', style: TextStyle(fontWeight: FontWeight.bold)),
                            const SizedBox(height: 12),
                            DropdownButtonFormField<String>(
                              value: zones.firstWhere((z) => z == controller.timeZoneId, orElse: () => controller.timeZoneId),
                              items: zones.map((z) => DropdownMenuItem(value: z, child: Text(z))).toList(),
                              onChanged: (z) {
                                if (z != null) selected = z;
                              },
                              decoration: const InputDecoration(border: OutlineInputBorder()),
                            ),
                            const SizedBox(height: 12),
                            FilledButton(
                              onPressed: () async {
                                await controller.updateTimeZone(selected);
                                if (ctx.mounted) Navigator.pop(ctx);
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text('Zona waktu diubah ke $selected')),
                                  );
                                }
                              },
                              child: const Text('Simpan'),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            Card(
              child: ListTile(
                leading: const Icon(Icons.my_location),
                title: const Text('Ambil dari Lokasi Anda'),
                subtitle: const Text('Deteksi otomatis dari GPS'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () async {
                  await controller.refreshTimeZoneFromLocation();
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Zona waktu: ${controller.timeZoneId}')),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            Text('Saat ini: ${controller.timeZoneId}', textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

 


