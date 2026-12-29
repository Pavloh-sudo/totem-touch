import 'package:flutter/material.dart';

import '../../../../core/layout/kiosk_layout.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_surfaces.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../data/models/stored_registration.dart';
import '../../../../data/repositories/interest_submission_repository.dart';
import '../../../../shared/buttons/kiosk_buttons.dart';

class AdminRecordsDialog extends StatefulWidget {
  const AdminRecordsDialog({required this.repository, super.key});

  final InterestSubmissionRepository repository;

  @override
  State<AdminRecordsDialog> createState() => _AdminRecordsDialogState();
}

class _AdminRecordsDialogState extends State<AdminRecordsDialog> {
  late Future<List<StoredRegistration>> _records;
  late final ScrollController _scrollController;
  String? _deletingId;
  String? _message;
  Color _messageColor = AppColors.brandPrimary;
  bool _changed = false;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _records = widget.repository.getAll();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _requestDelete(StoredRegistration record) async {
    if (_deletingId != null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _DeleteRecordDialog(record: record),
    );
    if (confirmed != true || !mounted) return;

    setState(() {
      _deletingId = record.session.sessionId;
      _message = null;
    });
    try {
      final result = await widget.repository.deleteRecord(
        record.session.sessionId,
      );
      if (!mounted) return;
      setState(() {
        _changed = true;
        _records = widget.repository.getAll();
        if (result.deletedEverywhere) {
          _message = 'Registro eliminado del kiosco y del servidor.';
          _messageColor = AppColors.successGreen;
        } else {
          _message =
              'Registro eliminado de este kiosco. No se pudo confirmar el borrado en el servidor; su copia podría seguir ahí.';
          _messageColor = AppColors.techCyan;
        }
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _message = 'No se pudo eliminar el registro de este kiosco.';
        _messageColor = AppColors.brandPrimary;
      });
    } finally {
      if (mounted) setState(() => _deletingId = null);
    }
  }

  void _close() => Navigator.of(context).pop(_changed);

  @override
  Widget build(BuildContext context) {
    final layout = KioskLayoutScope.of(context);
    final compact = layout.isCompact;
    final maximumHeight = MediaQuery.sizeOf(context).height * 0.88;
    return PopScope(
      canPop: _deletingId == null,
      child: Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: EdgeInsets.symmetric(
          horizontal: compact ? 12 : 54,
          vertical: compact ? 12 : 34,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 900, maxHeight: maximumHeight),
          child: Container(
            padding: EdgeInsets.all(compact ? 16 : 24),
            decoration: AppSurfaces.card(),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Registros guardados',
                            style: AppTypography.screenTitle.copyWith(
                              fontSize: compact ? 25 : 30,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Revisa y elimina únicamente capturas de prueba antes de exportar.',
                            style: AppTypography.body.copyWith(
                              fontSize: compact ? 14 : 16,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    KioskIconButton(
                      key: const ValueKey('close-admin-records'),
                      icon: Icons.close_rounded,
                      semanticLabel: 'Cerrar registros guardados',
                      onPressed: _deletingId == null ? _close : null,
                    ),
                  ],
                ),
                if (_message != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: _messageColor.withValues(alpha: 0.09),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      _message!,
                      style: AppTypography.auxiliary.copyWith(
                        color: _messageColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Expanded(
                  child: FutureBuilder<List<StoredRegistration>>(
                    future: _records,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState != ConnectionState.done) {
                        return const Center(
                          child: CircularProgressIndicator(
                            color: AppColors.brandPrimary,
                          ),
                        );
                      }
                      final records = (snapshot.data ?? const []).reversed
                          .toList(growable: false);
                      if (records.isEmpty) {
                        return const _EmptyRecords();
                      }
                      return Scrollbar(
                        controller: _scrollController,
                        thumbVisibility: !compact,
                        child: ListView.separated(
                          controller: _scrollController,
                          padding: EdgeInsets.only(right: compact ? 0 : 8),
                          itemCount: records.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 9),
                          itemBuilder: (context, index) {
                            final record = records[index];
                            return _RecordTile(
                              record: record,
                              deleting: _deletingId == record.session.sessionId,
                              blocked: _deletingId != null,
                              onDelete: () => _requestDelete(record),
                            );
                          },
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RecordTile extends StatelessWidget {
  const _RecordTile({
    required this.record,
    required this.deleting,
    required this.blocked,
    required this.onDelete,
  });

  final StoredRegistration record;
  final bool deleting;
  final bool blocked;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final compact = KioskLayoutScope.of(context).isCompact;
    final session = record.session;
    final completedAt = session.completedAt ?? record.savedAt;
    final date =
        '${completedAt.day.toString().padLeft(2, '0')}/'
        '${completedAt.month.toString().padLeft(2, '0')}/'
        '${completedAt.year}';
    final time =
        '${completedAt.hour.toString().padLeft(2, '0')}:'
        '${completedAt.minute.toString().padLeft(2, '0')}';
    final interestCount = session.interestPaths.length;
    final details =
        '$date · $time  •  $interestCount '
        '${interestCount == 1 ? 'interés' : 'intereses'}';

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 12 : 16,
        vertical: compact ? 12 : 13,
      ),
      decoration: AppSurfaces.card(),
      child: Row(
        children: [
          Container(
            width: compact ? 40 : 46,
            height: compact ? 40 : 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.techCyan.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Text(
              '${record.localIndex}',
              style: AppTypography.subtitle.copyWith(
                color: AppColors.techCyan,
                fontSize: compact ? 14 : 16,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  session.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.subtitle.copyWith(
                    fontSize: compact ? 15 : 17,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  details,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.auxiliary.copyWith(
                    color: AppColors.graphite,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (!compact) ...[
                  const SizedBox(height: 2),
                  Text(
                    '${session.kioskId}  •  ${session.eventId}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.auxiliary.copyWith(fontSize: 12),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              color:
                  (record.isPending
                          ? AppColors.techCyan
                          : AppColors.successGreen)
                      .withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              record.isPending ? 'Pendiente' : 'Sincronizado',
              style: AppTypography.auxiliary.copyWith(
                color: record.isPending
                    ? AppColors.techCyan
                    : AppColors.successGreen,
                fontSize: compact ? 10 : 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 8),
          KioskIconButton(
            key: ValueKey('delete-record-${session.sessionId}'),
            icon: Icons.delete_outline_rounded,
            semanticLabel: 'Eliminar registro ${record.localIndex}',
            state: deleting
                ? KioskButtonState.loading
                : blocked
                ? KioskButtonState.disabled
                : KioskButtonState.normal,
            onPressed: blocked ? null : onDelete,
          ),
        ],
      ),
    );
  }
}

class _EmptyRecords extends StatelessWidget {
  const _EmptyRecords();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.inbox_outlined,
            size: 58,
            color: AppColors.steel.withValues(alpha: 0.8),
          ),
          const SizedBox(height: 10),
          Text('No hay registros guardados.', style: AppTypography.subtitle),
        ],
      ),
    );
  }
}

class _DeleteRecordDialog extends StatelessWidget {
  const _DeleteRecordDialog({required this.record});

  final StoredRegistration record;

  @override
  Widget build(BuildContext context) {
    final compact = KioskLayoutScope.of(context).isCompact;
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(
        horizontal: compact ? 12 : 130,
        vertical: compact ? 10 : 24,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 690),
        child: Container(
          padding: EdgeInsets.all(compact ? 16 : 24),
          decoration: AppSurfaces.card(),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: AppColors.brandPrimary.withValues(alpha: 0.10),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.delete_forever_rounded,
                    color: AppColors.brandPrimary,
                    size: 38,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  '¿Estás seguro?',
                  textAlign: TextAlign.center,
                  style: AppTypography.screenTitle.copyWith(
                    fontSize: compact ? 24 : 28,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Se eliminará el registro de “${record.session.name}”. '
                  'Intentaremos borrarlo del servidor y siempre se quitará de este kiosco.',
                  textAlign: TextAlign.center,
                  style: AppTypography.body.copyWith(
                    fontSize: compact ? 14 : 16,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Si el servidor no responde, solo se borrará de este kiosco y te lo indicaremos al terminar.',
                  textAlign: TextAlign.center,
                  style: AppTypography.auxiliary.copyWith(
                    color: AppColors.graphite,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 20),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final cancel = KioskSecondaryButton(
                      label: 'No, conservarlo',
                      height: 56,
                      onPressed: () => Navigator.of(context).pop(false),
                    );
                    final remove = KioskDangerButton(
                      key: const ValueKey('confirm-record-deletion'),
                      label: 'Sí, borrar registro',
                      icon: Icons.delete_forever_rounded,
                      height: 56,
                      onPressed: () => Navigator.of(context).pop(true),
                    );
                    if (constraints.maxWidth < 470) {
                      return Column(
                        children: [
                          SizedBox(width: double.infinity, child: remove),
                          const SizedBox(height: 8),
                          SizedBox(width: double.infinity, child: cancel),
                        ],
                      );
                    }
                    return Row(
                      children: [
                        Expanded(child: cancel),
                        const SizedBox(width: 10),
                        Expanded(child: remove),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
