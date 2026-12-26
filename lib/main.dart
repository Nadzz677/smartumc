import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'core/academics/academic_models.dart';
import 'core/academics/academic_repository.dart';
import 'core/academics/firebase_academic_repository.dart';
import 'core/authentication/auth_service.dart';
import 'core/authentication/auth_state.dart';
import 'core/authentication/firebase_auth_repository.dart';
import 'core/constants/user_role.dart';
import 'core/design_system/app_colors.dart';
import 'core/design_system/app_theme.dart';
import 'core/design_system/widgets/login_background.dart';
import 'features/authentication/authentication_gate.dart';
import 'features/authentication/splash_screen.dart';
import 'features/student/portal/student_portal_repository.dart';
import 'features/student/settings/student_settings_controller.dart';
import 'firebase_options.dart';

const _useFirebaseEmulators = bool.fromEnvironment(
  'SMARTUMC_USE_FIREBASE_EMULATORS',
  defaultValue: false,
);
const _firebaseEmulatorHostOverride = String.fromEnvironment(
  'SMARTUMC_FIREBASE_EMULATOR_HOST',
  defaultValue: '',
);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SmartUMCBootstrapApp());
}

Future<({AuthService authService, AcademicRepository academicRepository})>
_initializeBackend() async {
  final baseOptions = DefaultFirebaseOptions.currentPlatform;
  final options = _useFirebaseEmulators
      ? FirebaseOptions(
          apiKey: baseOptions.apiKey,
          appId: baseOptions.appId,
          messagingSenderId: baseOptions.messagingSenderId,
          projectId: 'demo-smartumc',
          authDomain: baseOptions.authDomain,
          storageBucket: baseOptions.storageBucket,
        )
      : baseOptions;
  await Firebase.initializeApp(options: options);

  if (_useFirebaseEmulators) {
    if (!kDebugMode) {
      throw StateError(
        'Firebase Emulators may only be enabled in a debug build.',
      );
    }
    final hasHostOverride = _firebaseEmulatorHostOverride.isNotEmpty;
    final host = hasHostOverride
        ? _firebaseEmulatorHostOverride
        : (kIsWeb || defaultTargetPlatform != TargetPlatform.android
              ? '127.0.0.1'
              : '10.0.2.2');
    await FirebaseAuth.instance.useAuthEmulator(
      host,
      9099,
      automaticHostMapping: !hasHostOverride,
    );
    FirebaseFirestore.instance.useFirestoreEmulator(
      host,
      8080,
      automaticHostMapping: !hasHostOverride,
    );
    FirebaseFunctions.instance.useFunctionsEmulator(
      host,
      5001,
      automaticHostMapping: !hasHostOverride,
    );
  }

  if (kIsWeb) {
    try {
      await FirebaseAuth.instance.setPersistence(Persistence.LOCAL);
    } catch (_) {
      // Keep startup resilient if the browser blocks persistence.
    }
  }

  final authService = AuthService(
    repository: FirebaseAuthRepository(
      auth: FirebaseAuth.instance,
      firestore: FirebaseFirestore.instance,
    ),
  );
  final academicRepository = FirebaseAcademicRepository(
    auth: FirebaseAuth.instance,
    firestore: FirebaseFirestore.instance,
  );
  return (authService: authService, academicRepository: academicRepository);
}

/// Renders the Figma SplashScreen on the very first frame while Firebase and
/// saved preferences initialize asynchronously in the background.
class SmartUMCBootstrapApp extends StatefulWidget {
  const SmartUMCBootstrapApp({super.key});

  @override
  State<SmartUMCBootstrapApp> createState() => _SmartUMCBootstrapAppState();
}

class _BootstrapData {
  const _BootstrapData({
    required this.authService,
    required this.academicRepository,
    required this.initialAuthState,
    this.portalRepository,
    this.initialTimetable,
    this.initialTimetableFuture,
  });

  final AuthService authService;
  final AcademicRepository academicRepository;
  final AuthState initialAuthState;
  final FirebaseStudentPortalRepository? portalRepository;
  final AcademicLoadState<List<TimetableEntry>>? initialTimetable;
  final Future<AcademicLoadState<List<TimetableEntry>>>? initialTimetableFuture;
}

class _SmartUMCBootstrapAppState extends State<SmartUMCBootstrapApp> {
  final StudentSettingsController _settingsController =
      StudentSettingsController();

  _BootstrapData? _bootstrapData;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    unawaited(_bootstrap());
  }

  Future<void> _bootstrap() async {
    final minSplash = Future<void>.delayed(
      kIsWeb ? Duration.zero : const Duration(milliseconds: 2400),
    );
    final prefsFuture = _settingsController.loadPreferences();

    try {
      final services = await _initializeBackend();
      AuthState initialAuthState;
      try {
        initialAuthState = await services.authService.authStateChanges.first;
      } catch (_) {
        initialAuthState = const AuthFailure(
          'Unable to verify your account. Please try again.',
        );
      }

      FirebaseStudentPortalRepository? portalRepository;
      AcademicLoadState<List<TimetableEntry>>? initialTimetable;
      Future<AcademicLoadState<List<TimetableEntry>>>? timetableFuture;

      if (initialAuthState is Authenticated &&
          initialAuthState.user.role == UserRole.student) {
        portalRepository = FirebaseStudentPortalRepository()
          ..prewarm(initialAuthState.user.uid);
        final rawTimetableFuture = services.academicRepository
            .getStudentTimetable()
            .then((state) {
              initialTimetable = state;
              return state;
            });
        timetableFuture = rawTimetableFuture;
        await Future.wait<void>([
          minSplash,
          prefsFuture,
          rawTimetableFuture
              .then<void>((_) {})
              .timeout(const Duration(seconds: 4), onTimeout: () {}),
        ]);
      } else {
        await Future.wait<void>([minSplash, prefsFuture]);
      }

      if (!mounted) {
        portalRepository?.dispose();
        return;
      }
      _bootstrapData?.portalRepository?.dispose();
      setState(() {
        _bootstrapData = _BootstrapData(
          authService: services.authService,
          academicRepository: services.academicRepository,
          initialAuthState: initialAuthState,
          portalRepository: portalRepository,
          initialTimetable: initialTimetable,
          initialTimetableFuture: timetableFuture,
        );
        _failed = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    _bootstrapData?.portalRepository?.dispose();
    _bootstrapData = null;
    _settingsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _settingsController,
      builder: (context, _) {
        final data = _bootstrapData;
        final Widget home;
        if (data != null) {
          home = AuthenticationGate(
            key: const ValueKey('bootstrap-ready'),
            authService: data.authService,
            academicRepository: data.academicRepository,
            settingsController: _settingsController,
            initialAuthState: data.initialAuthState,
            portalRepository: data.portalRepository,
            initialTimetable: data.initialTimetable,
            initialTimetableFuture: data.initialTimetableFuture,
            statusTransitionDuration: Duration.zero,
          );
        } else if (_failed) {
          home = Scaffold(
            key: const ValueKey('bootstrap-error'),
            body: LoginBackground(
              child: SafeArea(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.cloud_off_outlined,
                          size: 48,
                          color: AppColors.brandNavy,
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Unable to start SmartUMC',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.brandNavy,
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Please check your connection and try again.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.slate),
                        ),
                        const SizedBox(height: 20),
                        FilledButton(
                          onPressed: () {
                            setState(() => _failed = false);
                            unawaited(_bootstrap());
                          },
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        } else {
          home = const SplashScreen(key: ValueKey('bootstrap-splash'));
        }

        return MaterialApp(
          title: 'SmartUMC',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: _settingsController.themeMode,
          themeAnimationDuration: const Duration(milliseconds: 350),
          themeAnimationCurve: Curves.easeInOutCubic,
          builder: AppTheme.shadBuilder,
          home: AnimatedSwitcher(
            duration: const Duration(milliseconds: 350),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            child: home,
          ),
        );
      },
    );
  }
}

class SmartUMCApp extends StatefulWidget {
  const SmartUMCApp({
    required this.authService,
    required this.academicRepository,
    this.settingsController,
    this.authStatusTransitionDuration = Duration.zero,
    super.key,
  });

  final AuthService authService;
  final AcademicRepository academicRepository;
  final StudentSettingsController? settingsController;
  final Duration authStatusTransitionDuration;

  @override
  State<SmartUMCApp> createState() => _SmartUMCAppState();
}

class _SmartUMCAppState extends State<SmartUMCApp> {
  StudentSettingsController? _ownedSettingsController;

  StudentSettingsController get _settingsController =>
      widget.settingsController ??
      (_ownedSettingsController ??= StudentSettingsController());

  @override
  void initState() {
    super.initState();
    if (widget.settingsController == null) {
      unawaited(_settingsController.loadPreferences());
    }
  }

  @override
  void dispose() {
    _ownedSettingsController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _settingsController,
      builder: (context, _) {
        return MaterialApp(
          title: 'SmartUMC',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: _settingsController.themeMode,
          themeAnimationDuration: const Duration(milliseconds: 350),
          themeAnimationCurve: Curves.easeInOutCubic,
          builder: AppTheme.shadBuilder,
          home: AuthenticationGate(
            authService: widget.authService,
            academicRepository: widget.academicRepository,
            settingsController: _settingsController,
            statusTransitionDuration: widget.authStatusTransitionDuration,
          ),
        );
      },
    );
  }
}
