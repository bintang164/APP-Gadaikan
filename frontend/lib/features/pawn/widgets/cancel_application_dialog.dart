import 'package:material_ui/material_ui.dart';

import '../../../core/models/gadaikan_models.dart';
import '../../../core/theme/app_colors.dart';

/// Dialog konfirmasi pembatalan pengajuan. Mengembalikan `true` bila
/// nasabah menekan "Ya, Batalkan".
Future<bool> showCancelApplicationDialog(
  BuildContext context,
  PawnApplication application,
) async {
  final bool? confirmed = await showDialog<bool>(
    context: context,
    builder: (BuildContext ctx) => AlertDialog(
      title: const Text('Batalkan Pengajuan?'),
      content: Text(
        'Pengajuan ${application.code} (${application.itemTitle}) akan '
        'dibatalkan dan tidak diproses lebih lanjut oleh petugas. '
        'Tindakan ini tidak dapat dibatalkan kembali.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Tetap Lanjut'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
          onPressed: () => Navigator.of(ctx).pop(true),
          child: const Text('Ya, Batalkan'),
        ),
      ],
    ),
  );
  return confirmed == true;
}
