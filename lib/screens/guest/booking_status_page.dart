import 'package:flutter/material.dart';
import '../../core/app_theme.dart';
import '../../core/time_utils.dart';
import '../../core/ui_widgets.dart';
import '../../models/booking.dart';
import '../../services/booking_service.dart';
import '../../services/room_service.dart';

/// Halaman cek status pengajuan tanpa login: pemohon memasukkan kode
/// pengajuan (yang tampil di halaman konfirmasi), lalu bisa membatalkan
/// selama statusnya masih Menunggu.
class BookingStatusPage extends StatefulWidget {
  final String? initialCode;
  const BookingStatusPage({super.key, this.initialCode});
  @override
  State<BookingStatusPage> createState() => _BookingStatusPageState();
}

class _BookingStatusPageState extends State<BookingStatusPage> {
  final code = TextEditingController();
  Booking? booking;
  String roomName = '';
  String? error;
  bool loading = false;
  bool cancelling = false;

  @override
  void initState() {
    super.initState();
    code.text = widget.initialCode ?? '';
    if (code.text.trim().isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => load());
    }
  }

  @override
  void dispose() {
    code.dispose();
    super.dispose();
  }

  Future<void> load({bool clear = true}) async {
    final text = code.text.trim();
    if (text.isEmpty) {
      setState(() => error = 'Masukkan kode pengajuan terlebih dahulu.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      loading = true;
      error = null;
      if (clear) booking = null;
    });
    try {
      final found = await BookingService().findById(text);
      if (!mounted) return;
      if (found == null) {
        setState(() {
          booking = null;
          error = 'Kode pengajuan tidak ditemukan. Periksa kembali kodenya.';
        });
        return;
      }
      var name = found.roomId;
      try {
        name = (await RoomService().get(found.roomId)).name;
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        booking = found;
        roomName = name;
      });
    } catch (e) {
      if (mounted) setState(() => error = 'Gagal memuat status: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> cancel() async {
    final b = booking;
    if (b == null || cancelling) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Batalkan Pengajuan?'),
        content: const Text(
          'Pengajuan yang dibatalkan tidak dapat diaktifkan kembali. '
          'Anda harus membuat pengajuan baru jika masih membutuhkan ruangan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Tidak'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Ya, Batalkan'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => cancelling = true);
    try {
      await BookingService().cancel(b.id);
      if (mounted) showSnack(context, 'Pengajuan berhasil dibatalkan.');
    } catch (e) {
      if (mounted) showSnack(context, 'Tidak dapat membatalkan: $e');
    } finally {
      if (mounted) setState(() => cancelling = false);
    }
    // Muat ulang agar status terbaru (termasuk jika admin sudah memproses).
    if (mounted) await load(clear: false);
  }

  String _timeRange(Booking b) {
    final s = toWib(b.startAt.toDate());
    final e = toWib(b.endAt.toDate());
    return '${two(s.hour)}.${two(s.minute)} – ${two(e.hour)}.${two(e.minute)} WIB';
  }

  String _message(Booking b) => switch (b.status) {
    'approved' =>
      'Pengajuan disetujui. Ruangan sudah dipesan pada jadwal tersebut. '
          'Untuk pembatalan setelah disetujui, hubungi admin JPTK.',
    'rejected' => 'Pengajuan ditolak oleh admin.',
    'cancelled' => 'Pengajuan ini sudah dibatalkan.',
    _ => 'Pengajuan sedang menunggu keputusan admin. '
        'Anda masih dapat membatalkannya selama berstatus Menunggu.',
  };

  @override
  Widget build(BuildContext context) {
    final b = booking;
    return Scaffold(
      appBar: AppBar(title: const Text('Cek Status Pengajuan')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const GradientBanner(
            title: 'Status Pengajuan',
            subtitle: 'Masukkan kode pengajuan Anda',
            icon: Icons.fact_check_outlined,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: code,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => load(),
            decoration: InputDecoration(
              hintText: 'Tempel kode pengajuan di sini',
              prefixIcon: const Icon(Icons.vpn_key_outlined),
              suffixIcon: IconButton(
                tooltip: 'Cari',
                icon: const Icon(Icons.search),
                onPressed: loading ? null : load,
              ),
            ),
          ),
          const SizedBox(height: 14),
          if (loading) const Center(child: CircularProgressIndicator()),
          if (error != null)
            Text(error!, style: const TextStyle(color: Palette.danger, fontSize: 12)),
          if (b != null) ...[
            Card(
              color: const Color(0xFFF0E9FA),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            roomName,
                            style: const TextStyle(
                              color: Palette.primaryDark,
                              fontWeight: FontWeight.w800,
                              fontSize: 17,
                            ),
                          ),
                        ),
                        StatusTag(status: b.status),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _message(b),
                      style: const TextStyle(fontSize: 12, color: Palette.softInk),
                    ),
                    const SizedBox(height: 14),
                    _Info('Tanggal', dateLong(toWib(b.startAt.toDate()))),
                    _Info('Waktu', _timeRange(b)),
                    _Info('Keperluan', b.purpose),
                    _Info('Instansi / Organisasi', b.institution),
                    _Info('Jumlah Peserta', '${b.attendees} orang'),
                    if (b.status == 'rejected' && b.adminNote.isNotEmpty)
                      _Info('Alasan Penolakan', b.adminNote),
                    if (b.status == 'cancelled' && b.cancelledAt != null)
                      _Info('Dibatalkan pada', stampLabel(b.cancelledAt!)),
                  ],
                ),
              ),
            ),
            if (b.canCancel) ...[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: cancelling ? null : cancel,
                icon: const Icon(Icons.cancel_outlined, color: Palette.danger),
                label: Text(
                  cancelling ? 'Membatalkan...' : 'Batalkan Pengajuan',
                  style: const TextStyle(color: Palette.danger),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _Info extends StatelessWidget {
  final String label, value;
  const _Info(this.label, this.value);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 11, color: Palette.softInk)),
        Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
      ],
    ),
  );
}
