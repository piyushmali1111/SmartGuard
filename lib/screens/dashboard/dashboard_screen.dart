import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:animate_do/animate_do.dart';
import 'package:go_router/go_router.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/garage_provider.dart';
import '../../providers/rssi_provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/garage_service.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen>
    with WidgetsBindingObserver {
  final LocalAuthentication _localAuth = LocalAuthentication();
  bool _isAuthenticating = false;
  bool _isOffline = false;
  DateTime? _trustedUntil;
  Timer? _trustTimer;
  StreamSubscription? _connectivitySub;
  int _failedAttempts = 0;
  bool _isLockedOut = false;
  int _lockoutSeconds = 0;
  Timer? _lockoutTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkConnectivity();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _connectivitySub?.cancel();
    _trustTimer?.cancel();
    _lockoutTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _performBiometricCheck();
    }
  }

  void _checkConnectivity() {
    _connectivitySub = Connectivity().onConnectivityChanged.listen((result) {
      if (mounted) {
        setState(() => _isOffline = result == ConnectivityResult.none);
      }
    });
  }

  Future<void> _performBiometricCheck() async {
    // Skip on first load
  }

  bool get _isTrusted {
    if (_trustedUntil == null) return false;
    return DateTime.now().isBefore(_trustedUntil!);
  }

  String get _trustedTimeRemaining {
    if (_trustedUntil == null) return '';
    final diff = _trustedUntil!.difference(DateTime.now());
    if (diff.isNegative) return '';
    final mins = diff.inMinutes;
    final secs = diff.inSeconds % 60;
    return '${mins}:${secs.toString().padLeft(2, '0')}';
  }

  void _startTrustedSession() {
    _trustedUntil = DateTime.now().add(const Duration(minutes: 2));
    _trustTimer?.cancel();
    _trustTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        if (!_isTrusted) {
          _trustTimer?.cancel();
          _trustedUntil = null;
        }
        setState(() {});
      }
    });
  }

  Future<bool> _authenticate() async {
    if (_isTrusted) return true;
    if (_isLockedOut) return false;

    setState(() => _isAuthenticating = true);

    try {
      final canAuth = await _localAuth.canCheckBiometrics ||
          await _localAuth.isDeviceSupported();

      if (!canAuth) {
        final result = await _showPinDialog();
        setState(() => _isAuthenticating = false);
        if (result) {
          _startTrustedSession();
          _failedAttempts = 0;
        } else {
          _handleFailedAttempt();
        }
        return result;
      }

      final authenticated = await _localAuth.authenticate(
        localizedReason: 'Authenticate to control the garage',
        options: const AuthenticationOptions(
          biometricOnly: false,
          stickyAuth: true,
        ),
      );

      setState(() => _isAuthenticating = false);

      if (authenticated) {
        _startTrustedSession();
        _failedAttempts = 0;
        return true;
      } else {
        _handleFailedAttempt();
        return false;
      }
    } catch (e) {
      setState(() => _isAuthenticating = false);
      // Biometric not available, fallback to PIN
      final result = await _showPinDialog();
      if (result) {
        _startTrustedSession();
        _failedAttempts = 0;
      }
      return result;
    }
  }

  void _handleFailedAttempt() {
    _failedAttempts++;
    // Log failed attempt
    final user = ref.read(currentUserProvider);
    if (user != null) {
      ref.read(garageServiceProvider).addLog(
            event: 'AUTH_FAILED',
            method: 'APP',
            userId: user.uid,
            details: 'Failed biometric/PIN attempt #$_failedAttempts',
          );
    }

    if (_failedAttempts >= 3) {
      _startLockout();
    }
  }

  void _startLockout() {
    setState(() {
      _isLockedOut = true;
      _lockoutSeconds = 30;
    });
    _lockoutTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          _lockoutSeconds--;
          if (_lockoutSeconds <= 0) {
            _isLockedOut = false;
            _failedAttempts = 0;
            timer.cancel();
          }
        });
      }
    });
  }

  Future<bool> _showPinDialog() async {
    String enteredPin = '';
    bool hasError = false;

    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                left: 32,
                right: 32,
                top: 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.textMuted,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Icon(
                    Icons.fingerprint,
                    color: AppColors.textPrimary,
                    size: 32,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Enter PIN',
                    style: GoogleFonts.spaceGrotesk(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 32),

                  // PIN dots
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(4, (index) {
                      final isFilled = index < enteredPin.length;
                      return Container(
                        width: 16,
                        height: 16,
                        margin: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: hasError
                              ? (isFilled
                                  ? AppColors.danger
                                  : Colors.transparent)
                              : (isFilled
                                  ? AppColors.textPrimary
                                  : Colors.transparent),
                          border: Border.all(
                            color: hasError
                                ? AppColors.danger
                                : AppColors.textSecondary,
                            width: 2,
                          ),
                        ),
                      );
                    }),
                  ),

                  if (hasError) ...[
                    const SizedBox(height: 12),
                    Text(
                      'Incorrect PIN',
                      style: GoogleFonts.spaceGrotesk(
                        fontSize: 13,
                        color: AppColors.danger,
                      ),
                    ),
                  ],

                  const SizedBox(height: 32),

                  // Numpad
                  ...List.generate(4, (row) {
                    final digits = row < 3
                        ? [row * 3 + 1, row * 3 + 2, row * 3 + 3]
                        : [-1, 0, -2]; // -1 = empty, -2 = backspace

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: digits.map((d) {
                          if (d == -1) {
                            return const SizedBox(width: 64, height: 64);
                          }
                          if (d == -2) {
                            return GestureDetector(
                              onTap: () {
                                HapticFeedback.lightImpact();
                                if (enteredPin.isNotEmpty) {
                                  setSheetState(() {
                                    hasError = false;
                                    enteredPin = enteredPin.substring(
                                        0, enteredPin.length - 1);
                                  });
                                }
                              },
                              child: Container(
                                width: 64,
                                height: 64,
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: AppColors.cardBorder),
                                ),
                                child: const Center(
                                  child: Icon(
                                    Icons.backspace_outlined,
                                    color: AppColors.textPrimary,
                                    size: 20,
                                  ),
                                ),
                              ),
                            );
                          }
                          return GestureDetector(
                            onTap: () async {
                              HapticFeedback.lightImpact();
                              if (enteredPin.length >= 4) return;
                              setSheetState(() {
                                hasError = false;
                                enteredPin += d.toString();
                              });
                              if (enteredPin.length == 4) {
                                final prefs =
                                    await SharedPreferences.getInstance();
                                final storedPin =
                                    prefs.getString('app_pin') ?? '';
                                if (enteredPin == storedPin) {
                                  if (context.mounted) {
                                    Navigator.of(context).pop(true);
                                  }
                                } else {
                                  setSheetState(() {
                                    hasError = true;
                                    enteredPin = '';
                                  });
                                }
                              }
                            },
                            child: Container(
                              width: 64,
                              height: 64,
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                shape: BoxShape.circle,
                                border: Border.all(color: AppColors.cardBorder),
                              ),
                              child: Center(
                                child: Text(
                                  d.toString(),
                                  style: GoogleFonts.spaceGrotesk(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    );
                  }),

                  const SizedBox(height: 16),
                ],
              ),
            );
          },
        );
      },
    );

    return result ?? false;
  }

  Future<void> _handleOpen() async {
    HapticFeedback.mediumImpact();
    final garageState = ref.read(garageStateProvider).valueOrNull;
    if (garageState == null) return;
    if (garageState.isCommandPending) return;

    final authenticated = await _authenticate();
    if (!authenticated) {
      if (mounted && !_isLockedOut) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Authentication failed — access denied',
              style: GoogleFonts.spaceGrotesk(color: AppColors.textPrimary),
            ),
            backgroundColor: AppColors.danger.withOpacity(0.3),
          ),
        );
      }
      return;
    }

    HapticFeedback.mediumImpact();
    final garageService = ref.read(garageServiceProvider);
    final user = ref.read(currentUserProvider);
    await garageService.sendCommand('open');
    if (user != null) {
      await garageService.addLog(
        event: 'DOOR_OPENED',
        method: 'APP',
        userId: user.uid,
        details: 'Opened via app',
      );
    }
  }

  Future<void> _handleClose() async {
    HapticFeedback.mediumImpact();
    final garageState = ref.read(garageStateProvider).valueOrNull;
    if (garageState == null) return;
    if (garageState.isCommandPending) return;
    if (garageState.safetyLock || garageState.presence) return;

    final authenticated = await _authenticate();
    if (!authenticated) {
      if (mounted && !_isLockedOut) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Authentication failed — access denied',
              style: GoogleFonts.spaceGrotesk(color: AppColors.textPrimary),
            ),
            backgroundColor: AppColors.danger.withOpacity(0.3),
          ),
        );
      }
      return;
    }

    if (mounted) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: AppColors.cardBorder),
          ),
          title: Text(
            'Close Garage?',
            style: GoogleFonts.spaceGrotesk(
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          content: Text(
            'Ensure no one is inside before closing.',
            style: GoogleFonts.spaceGrotesk(color: AppColors.textSecondary),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(
                'Cancel',
                style: GoogleFonts.spaceGrotesk(color: AppColors.textSecondary),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryButton,
                foregroundColor: AppColors.primaryButtonText,
              ),
              child: Text(
                'Close',
                style: GoogleFonts.spaceGrotesk(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      );

      if (confirmed != true) return;
    }

    HapticFeedback.mediumImpact();
    final garageService = ref.read(garageServiceProvider);
    final user = ref.read(currentUserProvider);
    await garageService.sendCommand('close');
    if (user != null) {
      await garageService.addLog(
        event: 'DOOR_CLOSED',
        method: 'APP',
        userId: user.uid,
        details: 'Closed via app',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final garageAsync = ref.watch(garageStateProvider);
    final alertsAsync = ref.watch(alertsProvider);
    final rssiData = ref.watch(rssiProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildAppBar(garageAsync),
      body: garageAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.textPrimary),
        ),
        error: (e, _) => _buildError(e.toString()),
        data: (garage) {
          return Column(
            children: [
              // Connectivity banner
              if (_isOffline)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                  color: AppColors.warning.withOpacity(0.2),
                  child: Row(
                    children: [
                      const Icon(Icons.wifi_off_rounded, 
                          size: 16, color: AppColors.warning),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'No internet — commands may not reach the garage',
                          style: GoogleFonts.spaceGrotesk(
                            fontSize: 12,
                            color: AppColors.warning,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      // Alert banner
                      alertsAsync.when(
                        data: (alerts) {
                          if (alerts['active'] == true) {
                            HapticFeedback.heavyImpact();
                            return FadeIn(
                              child: _buildAlertBanner(alerts),
                            );
                          }
                          return const SizedBox.shrink();
                        },
                        loading: () => const SizedBox.shrink(),
                        error: (_, __) => const SizedBox.shrink(),
                      ),

                      // Garage visual card
                      _buildGarageVisualCard(garage),

                      const SizedBox(height: 16),

                      // Control buttons
                      _buildControlButtons(garage),

                      const SizedBox(height: 16),

                      // Status grid
                      _buildStatusGrid(garage),

                      const SizedBox(height: 16),

                      // Mini RF Signal preview
                      _buildRfPreview(rssiData),

                      const SizedBox(height: 16),

                      // Quick action tiles
                      _buildQuickActions(),

                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(AsyncValue garageAsync) {
    final isConnected = garageAsync is AsyncData;

    return AppBar(
      backgroundColor: AppColors.background,
      elevation: 0,
      scrolledUnderElevation: 0,
      title: Row(
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: AppColors.textPrimary,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Center(
              child: Text(
                'SG',
                style: GoogleFonts.spaceGrotesk(
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryButtonText,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            'SmartGuard',
            style: GoogleFonts.spaceGrotesk(
              fontSize: 18,
              fontWeight: FontWeight.w500,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
      actions: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: isConnected ? AppColors.success : AppColors.danger,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 12),
        IconButton(
          icon: const Icon(Icons.notifications_outlined,
              color: AppColors.textPrimary, size: 22),
          onPressed: () {},
        ),
        IconButton(
          icon: const Icon(Icons.settings_outlined,
              color: AppColors.textSecondary, size: 22),
          onPressed: () => _showSettingsSheet(),
        ),
      ],
    );
  }

  Widget _buildAlertBanner(Map<String, dynamic> alerts) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.dangerTint,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.danger.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded,
              color: AppColors.danger, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  (alerts['type'] as String).toUpperCase(),
                  style: GoogleFonts.spaceGrotesk(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.danger,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  alerts['message'] as String,
                  style: GoogleFonts.spaceGrotesk(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGarageVisualCard(garageState) {
    final hasPresence = garageState.presence;

    return Container(
      width: double.infinity,
      height: 220,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: hasPresence
              ? AppColors.danger.withOpacity(0.4)
              : AppColors.cardBorder,
          width: hasPresence ? 1.5 : 1,
        ),
        boxShadow: hasPresence
            ? [
                BoxShadow(
                  color: AppColors.danger.withOpacity(0.1),
                  blurRadius: 20,
                  spreadRadius: 2,
                ),
              ]
            : null,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Spacer(),

          // Garage icon placeholder (instead of Lottie — user should add their own animations)
          Icon(
            garageState.isOpen || garageState.isOpening
                ? Icons.garage_rounded
                : Icons.garage_outlined,
            size: 72,
            color: garageState.isOpen
                ? AppColors.success
                : garageState.isOpening || garageState.isClosing
                    ? AppColors.textPrimary
                    : AppColors.textSecondary,
          ),

          const SizedBox(height: 8),

          // Status pill
          _buildStatusPill(garageState),

          const Spacer(),

          // Door position progress bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: TweenAnimationBuilder<double>(
              tween: Tween(
                begin: 0,
                end: garageState.doorPosition / 100.0,
              ),
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeInOut,
              builder: (context, value, _) {
                return Column(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: value,
                        backgroundColor: AppColors.cardBorder,
                        color: garageState.isOpen
                            ? AppColors.success
                            : AppColors.textSecondary,
                        minHeight: 4,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${garageState.doorPosition}%',
                      style: GoogleFonts.spaceGrotesk(
                        fontSize: 11,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),

          const SizedBox(height: 12),
        ],
      ),
    );
  }

  Widget _buildStatusPill(garageState) {
    Color pillColor;
    String pillText;
    bool showSpinner = false;

    if (garageState.isOpen) {
      pillColor = AppColors.success;
      pillText = 'OPEN';
    } else if (garageState.isClosed) {
      pillColor = AppColors.textSecondary;
      pillText = 'CLOSED';
    } else if (garageState.isOpening) {
      pillColor = AppColors.textPrimary;
      pillText = 'OPENING...';
      showSpinner = true;
    } else {
      pillColor = AppColors.textPrimary;
      pillText = 'CLOSING...';
      showSpinner = true;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: pillColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: pillColor.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showSpinner) ...[
            SizedBox(
              width: 10,
              height: 10,
              child: CircularProgressIndicator(
                strokeWidth: 1.5,
                color: pillColor,
              ),
            ),
            const SizedBox(width: 8),
          ] else ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: pillColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
          ],
          Text(
            pillText,
            style: GoogleFonts.spaceGrotesk(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: pillColor,
              letterSpacing: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControlButtons(garageState) {
    final isCloseBlocked =
        garageState.safetyLock || garageState.presence;
    final isPending = garageState.isCommandPending;

    return Column(
      children: [
        // Trusted session indicator
        if (_isTrusted)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'Trusted for $_trustedTimeRemaining',
              style: GoogleFonts.spaceGrotesk(
                fontSize: 12,
                color: AppColors.accentCyan,
              ),
            ),
          ),

        if (_isLockedOut)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'Locked out — retry in ${_lockoutSeconds}s',
              style: GoogleFonts.spaceGrotesk(
                fontSize: 12,
                color: AppColors.danger,
              ),
            ),
          ),

        Row(
          children: [
            // OPEN button
            Expanded(
              child: SizedBox(
                height: 56,
                child: ElevatedButton(
                  onPressed: (isPending || _isAuthenticating || _isLockedOut)
                      ? null
                      : _handleOpen,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryButton,
                    foregroundColor: AppColors.primaryButtonText,
                    disabledBackgroundColor: AppColors.primaryButton.withOpacity(0.5),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  child: _isAuthenticating
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.primaryButtonText,
                          ),
                        )
                      : isPending
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.primaryButtonText,
                              ),
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.lock_open_rounded, size: 20),
                                const SizedBox(width: 8),
                                Text(
                                  'OPEN',
                                  style: GoogleFonts.spaceGrotesk(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                    letterSpacing: 1.5,
                                  ),
                                ),
                              ],
                            ),
                ),
              ),
            ),

            const SizedBox(width: 12),

            // CLOSE button
            Expanded(
              child: SizedBox(
                height: 56,
                child: OutlinedButton(
                  onPressed: (isCloseBlocked ||
                          isPending ||
                          _isAuthenticating ||
                          _isLockedOut)
                      ? null
                      : _handleClose,
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AppColors.secondaryButton,
                    foregroundColor: AppColors.textPrimary,
                    disabledForegroundColor: AppColors.textMuted,
                    side: BorderSide(
                      color: isCloseBlocked
                          ? AppColors.textMuted
                          : AppColors.textPrimary,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: isPending
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.textPrimary,
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.lock_rounded,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              isCloseBlocked ? 'LOCKED' : 'CLOSE',
                              style: GoogleFonts.spaceGrotesk(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                                letterSpacing: 1.5,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatusGrid(garageState) {
    final lastUpdatedTime = garageState.lastUpdated > 0
        ? DateFormat('HH:mm').format(
            DateTime.fromMillisecondsSinceEpoch(garageState.lastUpdated))
        : '--:--';

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.4,
      children: [
        _statusCard(
          icon: '👤',
          label: 'PRESENCE',
          value: garageState.presence ? 'Detected' : 'Clear',
          valueColor: garageState.presence ? AppColors.danger : AppColors.success,
        ),
        _statusCard(
          icon: '🔒',
          label: 'SAFETY LOCK',
          value: garageState.safetyLock ? 'Active' : 'Inactive',
          valueColor:
              garageState.safetyLock ? AppColors.warning : AppColors.textSecondary,
        ),
        _statusCard(
          icon: '📡',
          label: 'ESP32 STATUS',
          value: garageState.isEspOnline ? 'Online' : 'Offline',
          valueColor:
              garageState.isEspOnline ? AppColors.success : AppColors.textSecondary,
        ),
        _statusCard(
          icon: '⚡',
          label: 'LAST EVENT',
          value: lastUpdatedTime,
          valueColor: AppColors.textPrimary,
        ),
      ],
    );
  }

  Widget _statusCard({
    required String icon,
    required String label,
    required String value,
    required Color valueColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(icon, style: const TextStyle(fontSize: 18)),
          const SizedBox(height: 6),
          Text(
            label,
            style: GoogleFonts.spaceGrotesk(
              fontSize: 10,
              color: AppColors.textMuted,
              letterSpacing: 1.5,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: GoogleFonts.spaceGrotesk(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRfPreview(rssiData) {
    final node1Data = rssiData.node1;
    final last20 = node1Data.length > 20
        ? node1Data.sublist(node1Data.length - 20)
        : node1Data;

    return GestureDetector(
      onTap: () {
        HapticFeedback.mediumImpact();
        context.go('/rssi');
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'RF Signal',
                  style: GoogleFonts.spaceGrotesk(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textPrimary,
                  ),
                ),
                const _LiveBadge(),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 80,
              child: last20.isEmpty
                  ? Center(
                      child: Text(
                        'Waiting for data...',
                        style: GoogleFonts.spaceGrotesk(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                    )
                  : LineChart(
                      LineChartData(
                        gridData: const FlGridData(show: false),
                        titlesData: const FlTitlesData(show: false),
                        borderData: FlBorderData(show: false),
                        lineTouchData: const LineTouchData(enabled: false),
                        minY: -100,
                        maxY: -30,
                        lineBarsData: [
                          LineChartBarData(
                            spots: List.generate(last20.length, (i) {
                              return FlSpot(
                                  i.toDouble(), last20[i].value);
                            }),
                            isCurved: true,
                            curveSmoothness: 0.3,
                            color: AppColors.accentCyan,
                            barWidth: 2,
                            isStrokeCapRound: true,
                            dotData: const FlDotData(show: false),
                            belowBarData: BarAreaData(
                              show: true,
                              color: AppColors.accentCyan.withOpacity(0.06),
                            ),
                          ),
                        ],
                      ),
                      duration: const Duration(milliseconds: 250),
                    ),
            ),
            const SizedBox(height: 8),
            Text(
              'Tap to view full RF monitor →',
              style: GoogleFonts.spaceGrotesk(
                fontSize: 11,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActions() {
    return Row(
      children: [
        Expanded(
          child: _quickActionTile(
            icon: Icons.history_rounded,
            label: 'Activity\nLogs',
            onTap: () {
              HapticFeedback.mediumImpact();
              context.go('/logs');
            },
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _quickActionTile(
            icon: Icons.people_rounded,
            label: 'Access\nControl',
            onTap: () {
              HapticFeedback.mediumImpact();
              context.go('/access');
            },
          ),
        ),
      ],
    );
  }

  Widget _quickActionTile({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 100,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: AppColors.textSecondary, size: 24),
            const SizedBox(height: 8),
            Text(
              label,
              style: GoogleFonts.spaceGrotesk(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
                height: 1.3,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildError(String error) {
    return Center(
      child: Container(
        margin: const EdgeInsets.all(32),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppColors.dangerTint,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.danger.withOpacity(0.3)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: AppColors.danger, size: 40),
            const SizedBox(height: 16),
            Text(
              'Connection Error',
              style: GoogleFonts.spaceGrotesk(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.danger,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              error,
              style: GoogleFonts.spaceGrotesk(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  void _showSettingsSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.textMuted,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Settings',
                style: GoogleFonts.spaceGrotesk(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 24),
              ListTile(
                leading: const Icon(Icons.pin_rounded, color: AppColors.textSecondary),
                title: Text(
                  'Set App PIN',
                  style: GoogleFonts.spaceGrotesk(color: AppColors.textPrimary),
                ),
                subtitle: Text(
                  'Change your backup PIN code',
                  style: GoogleFonts.spaceGrotesk(
                      fontSize: 12, color: AppColors.textMuted),
                ),
                onTap: () {
                  Navigator.pop(context);
                  context.push('/pin-setup');
                },
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }
}

class _LiveBadge extends StatefulWidget {
  const _LiveBadge();

  @override
  State<_LiveBadge> createState() => _LiveBadgeState();
}

class _LiveBadgeState extends State<_LiveBadge>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    )..repeat(reverse: true);
    _animation = Tween<double>(begin: 0.3, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Opacity(
          opacity: _animation.value,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.accentCyan.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.accentCyan.withOpacity(0.3)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 5,
                  height: 5,
                  decoration: const BoxDecoration(
                    color: AppColors.accentCyan,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 5),
                Text(
                  'LIVE',
                  style: GoogleFonts.spaceGrotesk(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppColors.accentCyan,
                    letterSpacing: 2.0,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
