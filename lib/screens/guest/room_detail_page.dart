import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../core/time_utils.dart';
import '../../core/ui_widgets.dart';
import '../../models/room.dart';
import '../../models/schedule.dart';
import '../../services/schedule_service.dart';
import 'booking_form_page.dart';

class RoomDetailPage extends StatefulWidget {
  final Room room;
  const RoomDetailPage({super.key, required this.room});
  @override
  State<RoomDetailPage> createState() => _RoomDetailPageState();
}

class _RoomDetailPageState extends State<RoomDetailPage> {
  DateTime day = todayWib();
  @override
  Widget build(BuildContext context) {
    final room = widget.room;
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Ruangan & Jadwal')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          RoomPhoto(room: room, height: 208),
          const SizedBox(height: 14),
          Text(
            room.name,
            style: const TextStyle(
              color: Palette.ink,
              fontSize: 21,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 7),
          Wrap(
            spacing: 14,
            children: [
              Text(
                '🏢 ${room.building}',
                style: const TextStyle(fontSize: 12, color: Palette.softInk),
              ),
              Text(
                'Lantai ${room.floor}',
                style: const TextStyle(fontSize: 12, color: Palette.softInk),
              ),
              Text(
                '${room.capacity} Orang',
                style: const TextStyle(fontSize: 12, color: Palette.softInk),
              ),
            ],
          ),
          const PageSectionTitle('Fasilitas'),
          if (room.facilities.isEmpty)
            const Text(
              'Belum ada data fasilitas untuk ruangan ini.',
              style: TextStyle(fontSize: 12, color: Palette.softInk),
            )
          else
            Wrap(
            spacing: 7,
            runSpacing: 4,
            children: room.facilities
                .map(
                  (item) => Chip(
                    label: Text(item, style: const TextStyle(fontSize: 12)),
                    backgroundColor: const Color(0xFFEEE5FB),
                    side: BorderSide.none,
                  ),
                )
                .toList(),
          ),
          const PageSectionTitle('Jadwal Ketersediaan'),
          OutlinedButton.icon(
            onPressed: () async {
              final d = await showDatePicker(
                context: context,
                initialDate: day,
                firstDate: todayWib(),
                lastDate: todayWib().add(const Duration(days: 365)),
              );
              if (d != null) setState(() => day = d);
            },
            icon: const Icon(Icons.calendar_month),
            label: Text(dateLong(day)),
          ),
          const SizedBox(height: 10),
          StreamBuilder<List<Schedule>>(
            stream: ScheduleService().watchForRoom(room.id),
            builder: (context, snapshot) {
              if (snapshot.hasError)
                return Text('Gagal menampilkan jadwal: ${snapshot.error}');
              if (!snapshot.hasData)
                return const Center(child: CircularProgressIndicator());
              return Column(
                children: [
                  for (final slot in bookingSlots)
                    _SlotRow(
                      slot: slot,
                      past: !slot.startUtc(day).isAfter(DateTime.now()),
                      available:
                          slot.startUtc(day).isAfter(DateTime.now()) &&
                          !snapshot.data!.any(
                            (s) =>
                                s.blocks(slot.startUtc(day), slot.endUtc(day)),
                          ),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => BookingFormPage(
                            room: room,
                            initialDate: day,
                            initialSlot: slot,
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 10),
          const Text(
            'Hijau = tersedia, merah = terpakai, abu-abu = waktu sudah lewat. Pilih slot hijau untuk mengajukan peminjaman.',
            style: TextStyle(fontSize: 11, color: Palette.softInk),
          ),
        ],
      ),
    );
  }
}

class _SlotRow extends StatelessWidget {
  final TimeSlot slot;
  final bool available;
  final bool past;
  final VoidCallback onTap;
  const _SlotRow({
    required this.slot,
    required this.available,
    required this.past,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) {
    final String label;
    final Color fg;
    final Color bg;
    if (available) {
      label = 'Tersedia';
      fg = Palette.success;
      bg = const Color(0xFFDCF4E5);
    } else if (past) {
      label = 'Sudah lewat';
      fg = Palette.softInk;
      bg = const Color(0xFFEDEAF2);
    } else {
      label = 'Terpakai';
      fg = Palette.danger;
      bg = const Color(0xFFFFE1E3);
    }
    return Card(
      child: ListTile(
        dense: true,
        title: Text(
          slot.label,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(label, style: TextStyle(color: fg, fontSize: 11)),
        ),
        onTap: available ? onTap : null,
      ),
    );
  }
}
