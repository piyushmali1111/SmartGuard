import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';

class PinSetupScreen extends StatefulWidget {
  const PinSetupScreen({super.key});

  @override
  State<PinSetupScreen> createState() => _PinSetupScreenState();
}

class _PinSetupScreenState extends State<PinSetupScreen>
    with SingleTickerProviderStateMixin {
  String _pin = '';
  String _confirmPin = '';
  bool _isConfirmStep = false;
  bool _hasError = false;
  late AnimationController _shakeController;
  late Animation<double> _shakeAnimation;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _shakeAnimation = Tween<double>(begin: 0, end: 12).animate(
      CurvedAnimation(parent: _shakeController, curve: Curves.elasticIn),
    );
  }

  @override
  void dispose() {
    _shakeController.dispose();
    super.dispose();
  }

  void _onDigit(int digit) {
    HapticFeedback.lightImpact();
    setState(() {
      _hasError = false;
      if (_isConfirmStep) {
        if (_confirmPin.length < 4) _confirmPin += digit.toString();
        if (_confirmPin.length == 4) _validateConfirm();
      } else {
        if (_pin.length < 4) _pin += digit.toString();
        if (_pin.length == 4) {
          Future.delayed(const Duration(milliseconds: 200), () {
            if (mounted) setState(() => _isConfirmStep = true);
          });
        }
      }
    });
  }

  void _onBackspace() {
    HapticFeedback.lightImpact();
    setState(() {
      _hasError = false;
      if (_isConfirmStep) {
        if (_confirmPin.isNotEmpty) {
          _confirmPin = _confirmPin.substring(0, _confirmPin.length - 1);
        }
      } else {
        if (_pin.isNotEmpty) {
          _pin = _pin.substring(0, _pin.length - 1);
        }
      }
    });
  }

  Future<void> _validateConfirm() async {
    if (_pin == _confirmPin) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('app_pin', _pin);
      if (mounted) context.go('/');
    } else {
      _shakeController.forward(from: 0);
      HapticFeedback.heavyImpact();
      setState(() {
        _hasError = true;
        _confirmPin = '';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentPin = _isConfirmStep ? _confirmPin : _pin;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(flex: 2),

              // Lock icon
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: const Icon(
                  Icons.lock_rounded,
                  color: AppColors.textPrimary,
                  size: 28,
                ),
              ),

              const SizedBox(height: 24),

              Text(
                _isConfirmStep ? 'Confirm PIN' : 'Set a 4-digit PIN',
                style: GoogleFonts.spaceGrotesk(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),

              const SizedBox(height: 8),

              Text(
                _isConfirmStep
                    ? 'Re-enter your PIN to confirm'
                    : 'This PIN is your backup for garage control',
                style: GoogleFonts.spaceGrotesk(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
              ),

              const SizedBox(height: 40),

              // PIN dots
              AnimatedBuilder(
                animation: _shakeAnimation,
                builder: (context, child) {
                  return Transform.translate(
                    offset: Offset(
                      _shakeController.isAnimating
                          ? _shakeAnimation.value *
                              ((_shakeController.value * 10).toInt().isEven
                                  ? 1
                                  : -1)
                          : 0,
                      0,
                    ),
                    child: child,
                  );
                },
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(4, (index) {
                    final isFilled = index < currentPin.length;
                    return Container(
                      width: 16,
                      height: 16,
                      margin: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _hasError
                            ? (isFilled ? AppColors.danger : Colors.transparent)
                            : (isFilled
                                ? AppColors.textPrimary
                                : Colors.transparent),
                        border: Border.all(
                          color: _hasError
                              ? AppColors.danger
                              : AppColors.textSecondary,
                          width: 2,
                        ),
                      ),
                    );
                  }),
                ),
              ),

              if (_hasError) ...[
                const SizedBox(height: 16),
                Text(
                  'PINs don\'t match. Try again.',
                  style: GoogleFonts.spaceGrotesk(
                    fontSize: 13,
                    color: AppColors.danger,
                  ),
                ),
              ],

              const Spacer(flex: 1),

              // Numpad
              _buildNumpad(),

              const Spacer(flex: 1),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNumpad() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [1, 2, 3]
              .map((d) => _numpadButton(d.toString(), () => _onDigit(d)))
              .toList(),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [4, 5, 6]
              .map((d) => _numpadButton(d.toString(), () => _onDigit(d)))
              .toList(),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [7, 8, 9]
              .map((d) => _numpadButton(d.toString(), () => _onDigit(d)))
              .toList(),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            const SizedBox(width: 64, height: 64),
            _numpadButton('0', () => _onDigit(0)),
            _numpadButton(
              '⌫',
              _onBackspace,
              isBackspace: true,
            ),
          ],
        ),
      ],
    );
  }

  Widget _numpadButton(String label, VoidCallback onTap,
      {bool isBackspace = false}) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 64,
        height: 64,
        decoration: BoxDecoration(
          color: AppColors.surface,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Center(
          child: isBackspace
              ? const Icon(
                  Icons.backspace_outlined,
                  color: AppColors.textPrimary,
                  size: 20,
                )
              : Text(
                  label,
                  style: GoogleFonts.spaceGrotesk(
                    fontSize: 22,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textPrimary,
                  ),
                ),
        ),
      ),
    );
  }
}
