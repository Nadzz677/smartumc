import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../core/design_system/app_colors.dart';
import 'attendance_location_service.dart';
import 'attendance_repository.dart';
import 'firebase_attendance_repository.dart';
import 'qr_attendance_models.dart';

typedef QrCameraViewBuilder =
    Widget Function(
      BuildContext context,
      ValueChanged<String> onQrDetected,
    );

class QrScannerScreen extends StatefulWidget {
  const QrScannerScreen({
    this.attendanceRepository,
    this.locationService,
    this.cameraBuilder,
    super.key,
  });

  final AttendanceRepository? attendanceRepository;
  final AttendanceLocationService? locationService;
  final QrCameraViewBuilder? cameraBuilder;

  @override
  State<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<QrScannerScreen> {
  late final AttendanceRepository _repository =
      widget.attendanceRepository ?? FirebaseAttendanceRepository();
  late final AttendanceLocationService _locationService =
      widget.locationService ?? const GeolocatorAttendanceLocationService();

  LocationAccessState _locationState = LocationAccessState.unknown;
  bool _scanLocked = false;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    unawaited(_refreshLocationAccess());
  }

  Future<void> _refreshLocationAccess() async {
    final status = await _locationService.checkAccessState();
    if (!mounted) return;
    setState(() => _locationState = status);
  }

  Future<void> _handleRequestLocation() async {
    final status = await _locationService.requestAccess();
    if (!mounted) return;
    setState(() => _locationState = status);
  }

  Future<void> _handleQrDetected(String rawValue) async {
    if (_scanLocked) return;
    setState(() {
      _scanLocked = true;
      _isSubmitting = true;
    });

    try {
      ParsedQrToken.parse(rawValue);
      final locationEvidence = await _locationService.collectPhysicalEvidence();
      if (mounted) {
        final refreshed = await _locationService.checkAccessState();
        if (mounted) {
          setState(() => _locationState = refreshed);
        }
      }

      final result = await _repository.submitQrAttendance(
        rawQrToken: rawValue,
        locationEvidence: locationEvidence,
      );

      if (!mounted) return;
      setState(() => _isSubmitting = false);
      await _showOutcomeSheet(
        success: true,
        title: 'Attendance Recorded',
        message: _successSummary(result),
        detail: 'Session: ${result.sessionId}',
      );
    } on FormatException catch (error) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      await _showOutcomeSheet(
        success: false,
        title: 'Invalid QR Code',
        message: error.message,
      );
    } on AttendanceSubmissionException catch (error) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      await _showOutcomeSheet(
        success: false,
        title: error.code == 'already-exists'
            ? 'Already Submitted'
            : 'Submission Failed',
        message: error.message,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      await _showOutcomeSheet(
        success: false,
        title: 'Submission Failed',
        message: 'Unable to submit attendance right now. Please try again.',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _scanLocked = false;
        });
      }
    }
  }

  String _successSummary(AttendanceSubmissionResult result) {
    return switch (result.locationEvidenceStatus) {
      'captured' => 'Attendance recorded with location verified.',
      'not_required' =>
        'Attendance recorded for this online session.',
      'permission_denied' =>
        'Attendance recorded without location because permission was denied.',
      'unavailable' || 'unreliable' =>
        'Attendance recorded without GPS coordinates.',
      'not_opened' =>
        'Attendance recorded with location services turned off.',
      _ => 'Attendance recorded.',
    };
  }

  Future<void> _showOutcomeSheet({
    required bool success,
    required String title,
    required String message,
    String? detail,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surfaceOf(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        final isDark = AppColors.isDark(sheetContext);
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: success
                            ? (isDark
                                  ? const Color(0xFF123328)
                                  : const Color(0xFFECFDF5))
                            : (isDark
                                  ? const Color(0xFF3A1A1E)
                                  : const Color(0xFFFEF2F2)),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        success
                            ? Icons.check_circle_outline
                            : Icons.error_outline,
                        color: success
                            ? (isDark
                                  ? const Color(0xFF34D399)
                                  : const Color(0xFF15803D))
                            : (isDark
                                  ? const Color(0xFFF87171)
                                  : const Color(0xFFDC2626)),
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        title,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.inkOf(sheetContext),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  message,
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.bodyOf(sheetContext),
                    height: 1.4,
                  ),
                ),
                if (detail != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    detail,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.mutedOf(sheetContext),
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                FilledButton(
                  key: const ValueKey('qr-outcome-action'),
                  onPressed: () => Navigator.pop(sheetContext),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.brandCyan,
                    foregroundColor: AppColors.white,
                    minimumSize: const Size.fromHeight(46),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(success ? 'Done' : 'Scan Again'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    return Scaffold(
      key: const ValueKey('student-screen-qr-scanner'),
      backgroundColor: AppColors.backgroundOf(context),
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'QR Scanner',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.inkOf(context),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppColors.surfaceOf(context),
                        borderRadius: BorderRadius.circular(24),
                        border: isDark
                            ? Border.all(color: AppColors.borderOf(context))
                            : null,
                        boxShadow: isDark
                            ? null
                            : const [
                          BoxShadow(
                            color: Color(0x40000000),
                            blurRadius: 2,
                            offset: Offset.zero,
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(24),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            if (widget.cameraBuilder != null)
                              widget.cameraBuilder!(context, _handleQrDetected)
                            else
                              _LiveCameraScanner(
                                onQrDetected: _handleQrDetected,
                              ),
                            const IgnorePointer(child: _ScannerFrameOverlay()),
                            if (_isSubmitting)
                              ColoredBox(
                                color: Colors.black.withValues(alpha: 0.45),
                                child: const Center(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      CircularProgressIndicator(
                                        color: AppColors.white,
                                      ),
                                      SizedBox(height: 12),
                                      Text(
                                        'Verifying attendance...',
                                        style: TextStyle(
                                          color: AppColors.white,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Align QR code within frame',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.inkOf(context),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: _LocationPermissionBadge(
                      state: _locationState,
                      onTap: _handleRequestLocation,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LiveCameraScanner extends StatefulWidget {
  const _LiveCameraScanner({required this.onQrDetected});

  final ValueChanged<String> onQrDetected;

  @override
  State<_LiveCameraScanner> createState() => _LiveCameraScannerState();
}

class _LiveCameraScannerState extends State<_LiveCameraScanner> {
  late final MobileScannerController _controller = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
    detectionSpeed: DetectionSpeed.normal,
  );
  bool _torchEnabled = false;

  @override
  void dispose() {
    unawaited(_controller.dispose());
    super.dispose();
  }

  Future<void> _toggleTorch() async {
    try {
      await _controller.toggleTorch();
      if (mounted) {
        setState(() => _torchEnabled = !_torchEnabled);
      }
    } catch (_) {
      // Ignore on devices/browsers without torch support.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        MobileScanner(
          controller: _controller,
          fit: BoxFit.cover,
          onDetect: (capture) {
            for (final barcode in capture.barcodes) {
              final raw = barcode.rawValue;
              if (raw != null && raw.trim().isNotEmpty) {
                widget.onQrDetected(raw);
                break;
              }
            }
          },
          placeholderBuilder: (context) => ColoredBox(
            color: AppColors.surfaceOf(context),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(
                    color: AppColors.accentOf(context),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Starting camera...',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AppColors.mutedOf(context),
                    ),
                  ),
                ],
              ),
            ),
          ),
          errorBuilder: (context, error) => _CameraErrorFallback(
            error: error,
            onRetry: () => unawaited(_controller.start()),
          ),
        ),
        Positioned(
          top: 12,
          right: 12,
          child: Material(
            color: Colors.black.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(999),
            child: IconButton(
              key: const ValueKey('qr-torch-toggle'),
              tooltip: _torchEnabled ? 'Turn off flash' : 'Turn on flash',
              onPressed: _toggleTorch,
              icon: Icon(
                _torchEnabled ? Icons.flash_on : Icons.flash_off,
                color: AppColors.white,
                size: 20,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _CameraErrorFallback extends StatelessWidget {
  const _CameraErrorFallback({required this.error, required this.onRetry});

  final MobileScannerException error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final permissionDenied =
        error.errorCode == MobileScannerErrorCode.permissionDenied;
    return ColoredBox(
      color: AppColors.surfaceOf(context),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.videocam_off_outlined,
                size: 40,
                color: AppColors.accentOf(context),
              ),
              const SizedBox(height: 12),
              Text(
                permissionDenied
                    ? 'Camera permission is required'
                    : 'Camera unavailable',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.inkOf(context),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                permissionDenied
                    ? 'Allow camera access to scan your lecturer\'s attendance QR code.'
                    : 'Check that a camera is available and try again.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.mutedOf(context),
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: onRetry,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.brandCyan,
                  minimumSize: const Size(140, 40),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('Retry Camera'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScannerFrameOverlay extends StatelessWidget {
  const _ScannerFrameOverlay();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxSide = constraints.biggest.shortestSide;
        final boxSize = (maxSide * 0.78).clamp(160.0, 280.0);
        return Center(
          child: SizedBox(
            width: boxSize,
            height: boxSize,
            child: Stack(
              children: [
                // Top-left corner bracket
                Positioned(top: 0, left: 0, child: _bar(32, 4)),
                Positioned(top: 0, left: 0, child: _bar(4, 32)),
                // Top-right corner bracket
                Positioned(top: 0, right: 0, child: _bar(32, 4)),
                Positioned(top: 0, right: 0, child: _bar(4, 32)),
                // Bottom-left corner bracket
                Positioned(bottom: 0, left: 0, child: _bar(32, 4)),
                Positioned(bottom: 0, left: 0, child: _bar(4, 32)),
                // Bottom-right corner bracket
                Positioned(bottom: 0, right: 0, child: _bar(32, 4)),
                Positioned(bottom: 0, right: 0, child: _bar(4, 32)),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _bar(double width, double height) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.brandCyan,
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}

class _LocationPermissionBadge extends StatelessWidget {
  const _LocationPermissionBadge({required this.state, required this.onTap});

  final LocationAccessState state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final (label, background, foreground) = switch (state) {
      LocationAccessState.ready => (
        'Location access ready',
        isDark ? const Color(0xFF123328) : const Color(0xFFECFDF5),
        isDark ? const Color(0xFF34D399) : const Color(0xFF15803D),
      ),
      LocationAccessState.deniedForever => (
        'Location denied · scan still allowed',
        isDark ? const Color(0xFF362813) : const Color(0xFFFFFBEB),
        isDark ? const Color(0xFFFBBF24) : const Color(0xFFB45309),
      ),
      LocationAccessState.serviceDisabled => (
        'Location off · tap to check',
        isDark ? const Color(0xFF362813) : const Color(0xFFFFFBEB),
        isDark ? const Color(0xFFFBBF24) : const Color(0xFFB45309),
      ),
      LocationAccessState.unknown || LocationAccessState.denied => (
        'Location permission required',
        isDark ? const Color(0xFF172B44) : const Color(0xFFEFF6FF),
        AppColors.accentOf(context),
      ),
    };

    return Material(
      color: background,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        key: const ValueKey('qr-location-indicator'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SvgPicture.asset(
                'assets/design/qr/map_pin.svg',
                width: 14,
                height: 14,
                colorFilter: ColorFilter.mode(foreground, BlendMode.srcIn),
                excludeFromSemantics: true,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: foreground,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
