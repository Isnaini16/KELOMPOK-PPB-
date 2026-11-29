import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../core/time_utils.dart';
import '../../core/ui_widgets.dart';
import '../../models/room.dart';
import '../../models/schedule.dart';
import '../../services/room_service.dart';
import '../../services/schedule_service.dart';

String _timeRange(Schedule s) {
  final a = toWib(s.startAt.toDate()), b = toWib(s.endAt.toDate());
  return '${two(a.hour)}.${two(a.minute)} – ${two(b.hour)}.${two(b.minute)} WIB';
}

DateTime _dayOf(Schedule s) {
  final d = toWib(s.startAt.toDate());
  return DateTime(d.year, d.month, d.day);
}

String _dayLabel(DateTime d) {
  final today = todayWib();
  if (d == today) return 'Hari ini • ${dateLong(d)}';
  if (d == today.add(const Duration(days: 1))) return 'Besok • ${dateLong(d)}';
  return dateLong(d);
}

/// Satu baris pengumuman: nama ruangan + jam. Tanpa email/kontak pemohon.
class BookingAnnouncementTile extends StatelessWidget {
  final String roomName;
  final Schedule schedule;
  final bool showDate;
  const BookingAnnouncementTile({
    super.key,
    required this.roomName,
    required this.schedule,
    this.showDate = false,
  });

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 8),
    child: ListTile(
      isThreeLine: schedule.applicantName.isNotEmpty,
      leading: const Icon(Icons.campaign_rounded, color: Palette.primary),
      title: Text(
        roomName,
        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
      ),
      subtitle: Text(
        [
          showDate
              ? '${dateLong(_dayOf(schedule))} • ${_timeRange(schedule)}'
              : _timeRange(schedule),
          if (schedule.applicantName.isNotEmpty)
            'Pemohon: ${schedule.applicantName}'
                '${schedule.institution.isNotEmpty ? ' (${schedule.institution})' : ''}',
        ].join('\n'),
        style: const TextStyle(fontSize: 12),
      ),
      trailing: const Text(
        'Dipinjam',
        style: TextStyle(color: Palette.danger, fontSize: 11),
      ),
    ),
  );
}

/// Mengambil jadwal peminjaman yang sudah disetujui dan belum lewat,
/// diurutkan dari yang terdekat. [builder] menerima daftar + peta nama ruangan.
class _UpcomingBookings extends StatelessWidget {
  final Widget Function(List<Schedule> items, Map<String, String> names)
  builder;
  const _UpcomingBookings({required this.builder});

  @override
  Widget build(BuildContext context) => StreamBuilder<List<Room>>(
    stream: RoomService().watch(),
    builder: (context, rooms) => StreamBuilder<List<Schedule>>(
      stream: ScheduleService().watchAll(),
      builder: (context, snap) {
        if (snap.hasError)
          return Text('Gagal membaca pengumuman: ${snap.error}');
        if (!snap.hasData || !rooms.hasData)
          return const LinearProgressIndicator();
        final now = DateTime.now();
        final items =
            snap.data!
                .where(
                  (s) =>
                      s.type == 'booking' &&
                      s.status == 'occupied' &&
                      s.endAt.toDate().isAfter(now),
                )
                .toList()
              ..sort((a, b) => a.startAt.compareTo(b.startAt));
        final names = {for (final r in rooms.data!) r.id: r.name};
        return builder(items, names);
      },
    ),
  );
}

/// Bagian "Pengumuman Peminjaman" di Beranda (5 terdekat).
class BookingAnnouncementPreview extends StatelessWidget {
  const BookingAnnouncementPreview({super.key});
  @override
  Widget build(BuildContext context) => _UpcomingBookings(
    builder: (items, names) {
      if (items.isEmpty) {
        return const Text(
          'Belum ada ruangan yang dipinjam.',
          style: TextStyle(fontSize: 12, color: Palette.softInk),
        );
      }
      return Column(
        children: [
          for (final s in items.take(5))
            BookingAnnouncementTile(
              roomName: names[s.roomId] ?? 'Ruangan',
              schedule: s,
              showDate: true,
            ),
        ],
      );
    },
  );
}

/// Halaman lengkap: semua peminjaman mendatang, dikelompokkan per tanggal.
class BookingAnnouncementPage extends StatelessWidget {
  const BookingAnnouncementPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Pengumuman Peminjaman')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Ruangan yang sudah dipinjam dan disetujui admin, beserta nama pemohonnya. Email dan nomor kontak tidak ditampilkan.',
          style: TextStyle(fontSize: 12, color: Palette.softInk),
        ),
        _UpcomingBookings(
          builder: (items, names) {
            if (items.isEmpty) {
              return const Padding(
                padding: EdgeInsets.only(top: 40),
                child: Center(child: Text('Belum ada ruangan yang dipinjam.')),
              );
            }
            final days = <DateTime>[];
            for (final s in items) {
              final d = _dayOf(s);
              if (!days.contains(d)) days.add(d);
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final d in days) ...[
                  PageSectionTitle(_dayLabel(d)),
                  for (final s in items.where((s) => _dayOf(s) == d))
                    BookingAnnouncementTile(
                      roomName: names[s.roomId] ?? 'Ruangan',
                      schedule: s,
                    ),
                ],
              ],
            );
          },
        ),
      ],
    ),
  );
}
