import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/audio/sound_controller.dart';
import '../../../core/audio/sound_effect.dart';
import '../../../core/layout/kiosk_layout.dart';
import '../../../core/platform/fullscreen_controller.dart';
import '../../../core/session/registration_session_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_surfaces.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/export/kiosk_excel_exporter.dart';
import '../../../data/models/kiosk_identity.dart';
import '../../../data/repositories/interest_submission_repository.dart';
import '../../../shared/buttons/kiosk_buttons.dart';
import '../../../shared/keyboard/kiosk_virtual_keyboard.dart';
import 'widgets/admin_records_dialog.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({
    required this.repository,
    required this.exporter,
    required this.sessionController,
    required this.onBack,
    super.key,
  });

  final InterestSubmissionRepository repository;
  final KioskExcelExporter exporter;
  final RegistrationSessionController sessionController;
  final VoidCallback onBack;

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  late Future<RegistrationStorageSummary> _summary;
  bool _exporting = false;
  bool _checkingConnections = false;
  bool _clearingRecords = false;
  bool _savingIdentity = false;
  bool _openingRecords = false;
  bool _exitingFullscreen = false;
  bool _fullscreenActive = false;
  _StorageState _localState = _StorageState.checking;
  _StorageState _serverState = _StorageState.checking;

  @override
  void initState() {
    super.initState();
    _summary = widget.repository.getSummary();
    unawaited(_reviewStatuses(announce: false));
    unawaited(_refreshFullscreenState());
  }

  Future<void> _export() async {
    if (_exporting) return;
    setState(() => _exporting = true);
    try {
      final records = await widget.repository.getAll();
      final fileName = await widget.exporter.download(records);
      if (!mounted) return;
      _showMessage('Excel descargado: $fileName', success: true);
    } catch (_) {
      if (!mounted) return;
      _showMessage('No se pudo generar el Excel. Intenta de nuevo.');
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  void _testSound() {
    final sound = SoundControllerScope.maybeOf(context);
    if (sound != null) unawaited(sound.play(SoundEffect.success));
    _showMessage('Sonido listo.', success: true);
  }

  Future<void> _manageRecords() async {
    if (_openingRecords) return;
    setState(() => _openingRecords = true);
    try {
      final changed = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (context) => AdminRecordsDialog(repository: widget.repository),
      );
      if (changed == true && mounted) {
        setState(() {
          _summary = widget.repository.getSummary();
        });
      }
    } finally {
      if (mounted) setState(() => _openingRecords = false);
    }
  }

  Future<void> _refreshFullscreenState() async {
    final active = await isBrowserFullscreenActive();
    if (mounted) setState(() => _fullscreenActive = active);
  }

  Future<void> _toggleFullscreen() async {
    if (_exitingFullscreen) return;
    setState(() => _exitingFullscreen = true);
    if (_fullscreenActive) {
      final result = await exitBrowserFullscreen();
      if (!mounted) return;
      switch (result) {
        case FullscreenExitResult.exited:
          _showMessage('Pantalla completa cerrada.', success: true);
          break;
        case FullscreenExitResult.notActive:
          _showMessage(
            'El navegador ya no está en la pantalla completa de la aplicación.',
          );
          break;
        case FullscreenExitResult.unavailable:
          _showMessage(
            'Este navegador no permitió cerrar la pantalla completa.',
          );
          break;
      }
    } else {
      final result = await enterBrowserFullscreen();
      if (!mounted) return;
      switch (result) {
        case FullscreenEnterResult.entered:
        case FullscreenEnterResult.alreadyActive:
          _showMessage(
            'Pantalla completa activada. Desde aquí mismo podrás salir sin teclado.',
            success: true,
          );
          break;
        case FullscreenEnterResult.unavailable:
          _showMessage(
            'Este navegador no permitió activar la pantalla completa.',
          );
          break;
      }
    }
    await _refreshFullscreenState();
    if (mounted) setState(() => _exitingFullscreen = false);
  }

  Future<void> _editKioskIdentity() async {
    if (_savingIdentity) return;
    final identity = await showDialog<KioskIdentity>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _KioskIdentityDialog(
        kioskName: widget.sessionController.kioskId,
        eventName: widget.sessionController.eventId,
      ),
    );
    if (identity == null || !mounted) return;

    setState(() => _savingIdentity = true);
    try {
      await widget.repository.saveKioskIdentity(identity);
      widget.sessionController.updateOrigin(
        kioskName: identity.kioskName,
        eventName: identity.eventName,
      );
      if (!mounted) return;
      setState(() {});
      _showMessage(
        'Origen guardado. Se aplicará a los registros nuevos.',
        success: true,
      );
    } catch (_) {
      if (!mounted) return;
      _showMessage('No fue posible guardar el nombre del kiosco y el evento.');
    } finally {
      if (mounted) setState(() => _savingIdentity = false);
    }
  }

  Future<void> _reviewStatuses({bool announce = true}) async {
    if (_checkingConnections || _clearingRecords) return;
    setState(() {
      _checkingConnections = true;
      _localState = _StorageState.checking;
      _serverState = _StorageState.checking;
    });

    try {
      final results = await Future.wait([
        widget.repository.checkStorage(),
        widget.repository.checkServer(),
      ]);
      final localReady = results[0];
      final serverReady = results[1];

      if (localReady && serverReady) {
        await widget.repository.synchronize();
      }

      if (!mounted) return;
      setState(() {
        _localState = localReady
            ? _StorageState.ready
            : _StorageState.unavailable;
        _serverState = serverReady
            ? _StorageState.ready
            : _StorageState.unavailable;
        _summary = widget.repository.getSummary();
      });

      if (announce) {
        if (!localReady) {
          _showMessage('El almacenamiento de este kiosco no está disponible.');
        } else if (!serverReady) {
          _showMessage(
            'Guardado local listo. El servidor no respondió; los registros seguirán pendientes.',
          );
        } else {
          _showMessage(
            'Guardado local listo y servidor conectado.',
            success: true,
          );
        }
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _localState = _StorageState.unavailable;
        _serverState = _StorageState.unavailable;
      });
      if (announce) {
        _showMessage('No fue posible revisar los estados. Intenta de nuevo.');
      }
    } finally {
      if (mounted) setState(() => _checkingConnections = false);
    }
  }

  Future<void> _requestRecordsReset() async {
    if (_clearingRecords) return;

    final firstConfirmation = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => const _ResetConfirmationDialog(
        title: '¿Estás seguro?',
        message:
            'Esto borrará todos los registros guardados en este kiosco. No borrará archivos, otros sitios ni la copia del servidor.',
        confirmLabel: 'Continuar',
        cancelLabel: 'Cancelar',
      ),
    );
    if (firstConfirmation != true || !mounted) return;

    final finalConfirmation = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => const _ResetConfirmationDialog(
        title: '¿De verdad estás seguro?',
        message:
            'El contador local volverá a cero y esta acción no se puede deshacer en este kiosco.',
        confirmLabel: 'Sí, borrar registros',
        cancelLabel: 'No, conservarlos',
        finalStep: true,
      ),
    );
    if (finalConfirmation != true || !mounted) return;

    await _clearLocalRecords();
  }

  Future<void> _clearLocalRecords() async {
    setState(() => _clearingRecords = true);
    try {
      await widget.repository.clearAll();
      if (!mounted) return;
      setState(() {
        _summary = widget.repository.getSummary();
      });
      _showMessage(
        'Registros de este kiosco reiniciados. La copia del servidor no se borró.',
        success: true,
      );
    } catch (_) {
      if (!mounted) return;
      _showMessage('No fue posible reiniciar los registros. Intenta de nuevo.');
    } finally {
      if (mounted) setState(() => _clearingRecords = false);
    }
  }

  void _showMessage(String message, {bool success = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: success
              ? AppColors.successGreen
              : AppColors.brandPrimary,
        ),
      );
  }

  String _lastRegistration(DateTime? value) {
    if (value == null) return 'Sin registros';
    return '${value.hour.toString().padLeft(2, '0')}:'
        '${value.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<RegistrationStorageSummary>(
      future: _summary,
      builder: (context, snapshot) {
        final summary = snapshot.data;
        final loading = snapshot.connectionState != ConnectionState.done;
        if (KioskLayoutScope.of(context).isCompact) {
          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                Text(
                  'Administración',
                  style: AppTypography.screenTitle.copyWith(fontSize: 29),
                ),
                const SizedBox(height: 2),
                Text(
                  'Revisa los registros y el estado de guardado del kiosco.',
                  style: AppTypography.body.copyWith(fontSize: 15),
                ),
                const SizedBox(height: 12),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  mainAxisExtent: 104,
                  children: [
                    _AdminMetric(
                      label: 'Registros',
                      value: loading ? '—' : '${summary?.total ?? 0}',
                      icon: Icons.people_alt_outlined,
                    ),
                    _AdminMetric(
                      label: 'Pendientes',
                      value: loading ? '—' : '${summary?.pending ?? 0}',
                      icon: Icons.cloud_upload_outlined,
                      accent: AppColors.techCyan,
                    ),
                    _AdminMetric(
                      label: 'Sincronizados',
                      value: loading ? '—' : '${summary?.synced ?? 0}',
                      icon: Icons.cloud_done_outlined,
                      accent: AppColors.successGreen,
                    ),
                    _AdminMetric(
                      label: 'Último registro',
                      value: loading
                          ? '—'
                          : _lastRegistration(summary?.lastRegistrationAt),
                      icon: Icons.schedule_rounded,
                      accent: AppColors.graphite,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _KioskIdentityCard(
                  kioskName: widget.sessionController.kioskId,
                  eventName: widget.sessionController.eventId,
                  saving: _savingIdentity,
                  onEdit: _editKioskIdentity,
                ),
                const SizedBox(height: 12),
                _StorageStatusCard(
                  localState: _localState,
                  serverState: _serverState,
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: KioskPrimaryButton(
                    label: 'Exportar Excel',
                    icon: Icons.download_rounded,
                    height: 58,
                    state: _exporting
                        ? KioskButtonState.loading
                        : KioskButtonState.normal,
                    onPressed: _exporting ? null : _export,
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: KioskSecondaryButton(
                    label: _openingRecords
                        ? 'Abriendo registros'
                        : 'Gestionar registros',
                    icon: Icons.manage_search_rounded,
                    height: 58,
                    state: _openingRecords
                        ? KioskButtonState.loading
                        : KioskButtonState.normal,
                    onPressed: _openingRecords ? null : _manageRecords,
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: KioskSecondaryButton(
                    label: _exitingFullscreen
                        ? 'Cambiando pantalla completa'
                        : _fullscreenActive
                        ? 'Salir de pantalla completa'
                        : 'Activar pantalla completa',
                    icon: _fullscreenActive
                        ? Icons.fullscreen_exit_rounded
                        : Icons.fullscreen_rounded,
                    height: 58,
                    state: _exitingFullscreen
                        ? KioskButtonState.loading
                        : KioskButtonState.normal,
                    onPressed: _exitingFullscreen ? null : _toggleFullscreen,
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: KioskSecondaryButton(
                    label: 'Probar sonido',
                    icon: Icons.volume_up_rounded,
                    height: 58,
                    onPressed: _testSound,
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: KioskSecondaryButton(
                    label: _checkingConnections
                        ? 'Revisando estados'
                        : 'Revisar estados',
                    icon: Icons.sync_rounded,
                    height: 58,
                    state: _checkingConnections
                        ? KioskButtonState.loading
                        : KioskButtonState.normal,
                    onPressed: _checkingConnections
                        ? null
                        : () => _reviewStatuses(),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: KioskSecondaryButton(
                    label: 'Volver al kiosco',
                    icon: Icons.arrow_back_rounded,
                    height: 58,
                    onPressed: widget.onBack,
                  ),
                ),
                const SizedBox(height: 10),
                KioskDangerButton(
                  label: _clearingRecords
                      ? 'Reiniciando registros'
                      : 'Reiniciar registros de prueba',
                  icon: Icons.delete_forever_rounded,
                  height: 58,
                  expand: true,
                  state: _clearingRecords
                      ? KioskButtonState.loading
                      : KioskButtonState.normal,
                  onPressed: _clearingRecords ? null : _requestRecordsReset,
                ),
                const SizedBox(height: 12),
              ],
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 6),
            Text('Administración', style: AppTypography.screenTitle),
            const SizedBox(height: 2),
            Text(
              'Revisa los registros y el estado de guardado del kiosco.',
              style: AppTypography.body.copyWith(fontSize: 16),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _AdminMetric(
                    label: 'Registros',
                    value: loading ? '—' : '${summary?.total ?? 0}',
                    icon: Icons.people_alt_outlined,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _AdminMetric(
                    label: 'Pendientes',
                    value: loading ? '—' : '${summary?.pending ?? 0}',
                    icon: Icons.cloud_upload_outlined,
                    accent: AppColors.techCyan,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _AdminMetric(
                    label: 'Sincronizados',
                    value: loading ? '—' : '${summary?.synced ?? 0}',
                    icon: Icons.cloud_done_outlined,
                    accent: AppColors.successGreen,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _AdminMetric(
                    label: 'Último registro',
                    value: loading
                        ? '—'
                        : _lastRegistration(summary?.lastRegistrationAt),
                    icon: Icons.schedule_rounded,
                    accent: AppColors.graphite,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _KioskIdentityCard(
              kioskName: widget.sessionController.kioskId,
              eventName: widget.sessionController.eventId,
              saving: _savingIdentity,
              onEdit: _editKioskIdentity,
            ),
            const SizedBox(height: 12),
            _StorageStatusCard(
              localState: _localState,
              serverState: _serverState,
            ),
            const Spacer(),
            Row(
              children: [
                Expanded(
                  child: KioskPrimaryButton(
                    label: 'Exportar Excel',
                    icon: Icons.download_rounded,
                    height: 60,
                    state: _exporting
                        ? KioskButtonState.loading
                        : KioskButtonState.normal,
                    onPressed: _exporting ? null : _export,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: KioskSecondaryButton(
                    label: _openingRecords
                        ? 'Abriendo registros'
                        : 'Gestionar registros',
                    icon: Icons.manage_search_rounded,
                    height: 60,
                    state: _openingRecords
                        ? KioskButtonState.loading
                        : KioskButtonState.normal,
                    onPressed: _openingRecords ? null : _manageRecords,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: KioskSecondaryButton(
                    label: _exitingFullscreen
                        ? 'Cambiando pantalla completa'
                        : _fullscreenActive
                        ? 'Salir de pantalla completa'
                        : 'Activar pantalla completa',
                    icon: _fullscreenActive
                        ? Icons.fullscreen_exit_rounded
                        : Icons.fullscreen_rounded,
                    height: 60,
                    state: _exitingFullscreen
                        ? KioskButtonState.loading
                        : KioskButtonState.normal,
                    onPressed: _exitingFullscreen ? null : _toggleFullscreen,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: KioskSecondaryButton(
                    label: 'Probar sonido',
                    icon: Icons.volume_up_rounded,
                    height: 60,
                    onPressed: _testSound,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: KioskSecondaryButton(
                    label: _checkingConnections
                        ? 'Revisando estados'
                        : 'Revisar estados',
                    icon: Icons.sync_rounded,
                    height: 60,
                    state: _checkingConnections
                        ? KioskButtonState.loading
                        : KioskButtonState.normal,
                    onPressed: _checkingConnections
                        ? null
                        : () => _reviewStatuses(),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: KioskSecondaryButton(
                    label: 'Volver al kiosco',
                    icon: Icons.arrow_back_rounded,
                    height: 60,
                    onPressed: widget.onBack,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            KioskDangerButton(
              label: _clearingRecords
                  ? 'Reiniciando registros'
                  : 'Reiniciar registros de prueba',
              icon: Icons.delete_forever_rounded,
              height: 60,
              expand: true,
              state: _clearingRecords
                  ? KioskButtonState.loading
                  : KioskButtonState.normal,
              onPressed: _clearingRecords ? null : _requestRecordsReset,
            ),
          ],
        );
      },
    );
  }
}

class _KioskIdentityCard extends StatelessWidget {
  const _KioskIdentityCard({
    required this.kioskName,
    required this.eventName,
    required this.saving,
    required this.onEdit,
  });

  final String kioskName;
  final String eventName;
  final bool saving;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final compact = KioskLayoutScope.of(context).isCompact;
    return Container(
      width: double.infinity,
      height: compact ? null : 96,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 14 : 18,
        vertical: 14,
      ),
      decoration: AppSurfaces.card(),
      child: Row(
        children: [
          Container(
            width: compact ? 44 : 48,
            height: compact ? 44 : 48,
            decoration: BoxDecoration(
              color: AppColors.brandPrimary.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(compact ? 13 : 15),
            ),
            child: const Icon(
              Icons.badge_outlined,
              color: AppColors.brandPrimary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Origen de los registros',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.subtitle.copyWith(
                    fontSize: compact ? 15 : 16,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Kiosco: $kioskName',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.auxiliary.copyWith(
                    color: AppColors.carbon,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  'Evento: $eventName',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.auxiliary.copyWith(
                    color: AppColors.graphite,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          KioskIconButton(
            icon: Icons.edit_rounded,
            semanticLabel: 'Cambiar nombre del kiosco y evento',
            state: saving ? KioskButtonState.loading : KioskButtonState.normal,
            onPressed: saving ? null : onEdit,
          ),
        ],
      ),
    );
  }
}

class _KioskIdentityDialog extends StatefulWidget {
  const _KioskIdentityDialog({
    required this.kioskName,
    required this.eventName,
  });

  final String kioskName;
  final String eventName;

  @override
  State<_KioskIdentityDialog> createState() => _KioskIdentityDialogState();
}

class _KioskIdentityDialogState extends State<_KioskIdentityDialog> {
  late final TextEditingController _kioskController;
  late final TextEditingController _eventController;
  late final FocusNode _kioskFocus;
  late final FocusNode _eventFocus;
  _IdentityField _activeField = _IdentityField.kiosk;

  bool get _canSave =>
      _kioskController.text.trim().isNotEmpty &&
      _eventController.text.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    _kioskController = TextEditingController(text: widget.kioskName)
      ..addListener(_refresh);
    _eventController = TextEditingController(text: widget.eventName)
      ..addListener(_refresh);
    _kioskController.selection = TextSelection.collapsed(
      offset: _kioskController.text.length,
    );
    _eventController.selection = TextSelection.collapsed(
      offset: _eventController.text.length,
    );
    _kioskFocus = FocusNode()..addListener(_handleKioskFocus);
    _eventFocus = FocusNode()..addListener(_handleEventFocus);
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  void _handleKioskFocus() {
    if (_kioskFocus.hasFocus && mounted) {
      setState(() => _activeField = _IdentityField.kiosk);
    }
  }

  void _handleEventFocus() {
    if (_eventFocus.hasFocus && mounted) {
      setState(() => _activeField = _IdentityField.event);
    }
  }

  TextEditingController get _activeController =>
      _activeField == _IdentityField.kiosk
      ? _kioskController
      : _eventController;

  FocusNode get _activeFocus =>
      _activeField == _IdentityField.kiosk ? _kioskFocus : _eventFocus;

  void _insert(String value) {
    final controller = _activeController;
    final current = controller.value;
    final selection = current.selection.isValid
        ? current.selection
        : TextSelection.collapsed(offset: current.text.length);
    final start = selection.start.clamp(0, current.text.length);
    final end = selection.end.clamp(0, current.text.length);
    final inserted = value.length == 1 && start == 0
        ? value.toUpperCase()
        : value;
    final text = current.text.replaceRange(start, end, inserted);
    controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: start + inserted.length),
    );
    _activeFocus.requestFocus();
  }

  void _backspace() {
    final controller = _activeController;
    final current = controller.value;
    if (current.text.isEmpty) return;
    final selection = current.selection.isValid
        ? current.selection
        : TextSelection.collapsed(offset: current.text.length);
    final start = selection.start.clamp(0, current.text.length);
    final end = selection.end.clamp(0, current.text.length);
    final removeStart = start == end ? (start - 1).clamp(0, start) : start;
    final text = current.text.replaceRange(removeStart, end, '');
    controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: removeStart),
    );
    _activeFocus.requestFocus();
  }

  void _keyboardDone() {
    if (_activeField == _IdentityField.kiosk) {
      _eventFocus.requestFocus();
      return;
    }
    _save();
  }

  void _save() {
    if (!_canSave) return;
    Navigator.of(context).pop(
      KioskIdentity(
        kioskName: _kioskController.text.trim(),
        eventName: _eventController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final compact = KioskLayoutScope.of(context).isCompact;
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(
        horizontal: compact ? 16 : 180,
        vertical: 20,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620),
        child: Container(
          padding: EdgeInsets.all(compact ? 20 : 28),
          decoration: AppSurfaces.card(),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Identificar este kiosco',
                  style: AppTypography.screenTitle.copyWith(
                    fontSize: compact ? 25 : 29,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Estos datos se guardan en cada registro nuevo y aparecen en el Excel.',
                  style: AppTypography.body.copyWith(
                    fontSize: compact ? 14 : 16,
                  ),
                ),
                const SizedBox(height: 18),
                _IdentityTextField(
                  key: const ValueKey('kiosk-name-field'),
                  controller: _kioskController,
                  focusNode: _kioskFocus,
                  label: 'Nombre del kiosco',
                  hint: 'Ej. Recepción principal',
                  autofocus: true,
                  textInputAction: TextInputAction.next,
                  onSubmitted: (_) => _eventFocus.requestFocus(),
                  onTap: () =>
                      setState(() => _activeField = _IdentityField.kiosk),
                ),
                const SizedBox(height: 12),
                _IdentityTextField(
                  key: const ValueKey('event-name-field'),
                  controller: _eventController,
                  focusNode: _eventFocus,
                  label: 'Nombre del evento',
                  hint: 'Ej. Expo Manufactura 2026',
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _save(),
                  onTap: () =>
                      setState(() => _activeField = _IdentityField.event),
                ),
                const SizedBox(height: 10),
                Text(
                  'Los registros anteriores conservan el nombre con el que fueron capturados.',
                  style: AppTypography.auxiliary.copyWith(fontSize: 12),
                ),
                const SizedBox(height: 20),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final stacked = constraints.maxWidth < 430;
                    final cancel = KioskSecondaryButton(
                      label: 'Cancelar',
                      height: 58,
                      onPressed: () => Navigator.of(context).pop(),
                    );
                    final save = KioskPrimaryButton(
                      label: 'Guardar datos',
                      icon: Icons.save_outlined,
                      height: 58,
                      state: _canSave
                          ? KioskButtonState.normal
                          : KioskButtonState.disabled,
                      onPressed: _canSave ? _save : null,
                    );
                    if (stacked) {
                      return Column(
                        children: [
                          SizedBox(width: double.infinity, child: save),
                          const SizedBox(height: 10),
                          SizedBox(width: double.infinity, child: cancel),
                        ],
                      );
                    }
                    return Row(
                      children: [
                        Expanded(child: cancel),
                        const SizedBox(width: 12),
                        Expanded(child: save),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 12),
                KioskVirtualKeyboard(
                  visible: true,
                  layout: KioskKeyboardLayout.text,
                  onText: _insert,
                  onBackspace: _backspace,
                  onDone: _keyboardDone,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _kioskController
      ..removeListener(_refresh)
      ..dispose();
    _eventController
      ..removeListener(_refresh)
      ..dispose();
    _kioskFocus
      ..removeListener(_handleKioskFocus)
      ..dispose();
    _eventFocus
      ..removeListener(_handleEventFocus)
      ..dispose();
    super.dispose();
  }
}

class _IdentityTextField extends StatelessWidget {
  const _IdentityTextField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.textInputAction,
    required this.onSubmitted,
    required this.onTap,
    this.focusNode,
    this.autofocus = false,
    super.key,
  });

  final TextEditingController controller;
  final FocusNode? focusNode;
  final String label;
  final String hint;
  final TextInputAction textInputAction;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onTap;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      focusNode: focusNode,
      autofocus: autofocus,
      textCapitalization: TextCapitalization.sentences,
      textInputAction: textInputAction,
      onSubmitted: onSubmitted,
      onTap: onTap,
      inputFormatters: [LengthLimitingTextInputFormatter(100)],
      style: AppTypography.field.copyWith(fontSize: 18),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        counterText: '',
        filled: true,
        fillColor: AppColors.pureWhite,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 17,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: AppColors.steel.withValues(alpha: 0.62),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.brandPrimary, width: 2),
        ),
      ),
    );
  }
}

enum _IdentityField { kiosk, event }

enum _StorageState { checking, ready, unavailable }

class _StorageStatusCard extends StatelessWidget {
  const _StorageStatusCard({
    required this.localState,
    required this.serverState,
  });

  final _StorageState localState;
  final _StorageState serverState;

  String get _description {
    if (localState == _StorageState.checking ||
        serverState == _StorageState.checking) {
      return 'Revisando dónde están guardándose los registros.';
    }
    if (localState == _StorageState.unavailable) {
      return 'El almacenamiento local no está disponible. No realices registros hasta revisarlo.';
    }
    if (serverState == _StorageState.unavailable) {
      return 'Puedes seguir usando el kiosco. Los pendientes se enviarán al recuperar conexión.';
    }
    return 'Cada registro se guarda primero aquí y después queda respaldado en el servidor.';
  }

  @override
  Widget build(BuildContext context) {
    final compact = KioskLayoutScope.of(context).isCompact;
    if (compact) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: AppSurfaces.card(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.techCyan.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: const Icon(
                    Icons.storage_rounded,
                    color: AppColors.techCyan,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Estado de guardado',
                        style: AppTypography.subtitle.copyWith(fontSize: 16),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _description,
                        style: AppTypography.auxiliary.copyWith(
                          fontSize: 12,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _StorageStatusPill(
                    label: 'En este kiosco',
                    state: localState,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _StorageStatusPill(
                    label: 'Servidor',
                    state: serverState,
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      height: 92,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: AppSurfaces.card(),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.techCyan.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.storage_rounded, color: AppColors.techCyan),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Estado de guardado',
                  style: AppTypography.subtitle.copyWith(fontSize: 17),
                ),
                const SizedBox(height: 2),
                Text(
                  _description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.auxiliary.copyWith(
                    fontSize: 12,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          _StorageStatusPill(label: 'En este kiosco', state: localState),
          const SizedBox(width: 8),
          _StorageStatusPill(label: 'Servidor', state: serverState),
        ],
      ),
    );
  }
}

class _StorageStatusPill extends StatelessWidget {
  const _StorageStatusPill({required this.label, required this.state});

  final String label;
  final _StorageState state;

  @override
  Widget build(BuildContext context) {
    final (status, color, icon) = switch (state) {
      _StorageState.checking => (
        'Revisando',
        AppColors.graphite,
        Icons.sync_rounded,
      ),
      _StorageState.ready => (
        label == 'Servidor' ? 'Conectado' : 'Listo',
        AppColors.successGreen,
        Icons.check_circle_rounded,
      ),
      _StorageState.unavailable => (
        'Sin conexión',
        AppColors.brandPrimary,
        Icons.error_outline_rounded,
      ),
    };

    return Container(
      width: KioskLayoutScope.of(context).isCompact ? null : 126,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 19),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.auxiliary.copyWith(
                    color: AppColors.carbon,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  status,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.auxiliary.copyWith(
                    color: color,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ResetConfirmationDialog extends StatelessWidget {
  const _ResetConfirmationDialog({
    required this.title,
    required this.message,
    required this.confirmLabel,
    required this.cancelLabel,
    this.finalStep = false,
  });

  final String title;
  final String message;
  final String confirmLabel;
  final String cancelLabel;
  final bool finalStep;

  @override
  Widget build(BuildContext context) {
    final compact = KioskLayoutScope.of(context).isCompact;
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(
        horizontal: compact ? 16 : 190,
        vertical: 20,
      ),
      child: Container(
        padding: const EdgeInsets.all(26),
        decoration: AppSurfaces.card(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: AppColors.brandPrimary.withValues(alpha: 0.10),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.delete_forever_rounded,
                color: AppColors.brandPrimary,
                size: 31,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: AppTypography.screenTitle.copyWith(fontSize: 27),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppTypography.body.copyWith(fontSize: 16),
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: KioskSecondaryButton(
                    label: cancelLabel,
                    height: 58,
                    onPressed: () => Navigator.of(context).pop(false),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: finalStep
                      ? KioskDangerButton(
                          label: confirmLabel,
                          height: 58,
                          onPressed: () => Navigator.of(context).pop(true),
                        )
                      : KioskPrimaryButton(
                          label: confirmLabel,
                          height: 58,
                          onPressed: () => Navigator.of(context).pop(true),
                        ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AdminMetric extends StatelessWidget {
  const _AdminMetric({
    required this.label,
    required this.value,
    required this.icon,
    this.accent = AppColors.brandPrimary,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 108,
      padding: const EdgeInsets.all(15),
      decoration: AppSurfaces.card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: accent, size: 24),
          const Spacer(),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.screenTitle.copyWith(fontSize: 26),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.auxiliary.copyWith(fontSize: 12),
          ),
        ],
      ),
    );
  }
}
