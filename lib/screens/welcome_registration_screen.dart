import 'package:flutter/material.dart';
import '../services/activation_repository.dart';
import '../services/connectivity_monitor.dart';
import '../services/device_activation_store.dart';
import '../services/http_activation_repository.dart';
import '../theme/app_colors.dart';
import '../widgets/connection_error_dialog.dart';
import 'pending_activation_screen.dart';
import 'splash_screen.dart';

/// First screen ever shown on a fresh install: a short registration form
/// (legal name, company name, mobile number). Submitting calls
/// register.php, which looks the phone number up first — a brand-new
/// phone inserts a row with IsActive=0 and moves on to
/// PendingActivationScreen; the same phone+name as an already-active row
/// (e.g. this customer reinstalled the app) skips straight into the app
/// instead; the same phone under a different name is rejected in place.
/// Shown once per install on a fresh registration (see
/// DeviceActivationStore.registrationId / AppLauncher in main.dart), and
/// reused as a "login" screen after logout (MainMenuScreen) — pre-filled
/// from the saved details so the customer can just confirm and continue.
class WelcomeRegistrationScreen extends StatefulWidget {
  final ActivationRepository? repository;

  const WelcomeRegistrationScreen({super.key, this.repository});

  @override
  State<WelcomeRegistrationScreen> createState() => _WelcomeRegistrationScreenState();
}

class _WelcomeRegistrationScreenState extends State<WelcomeRegistrationScreen> {
  late final ActivationRepository _repository = widget.repository ?? HttpActivationRepository();

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _companyController = TextEditingController();
  final _phoneController = TextEditingController();
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    // Pre-fill from whatever was saved at first registration — lets this
    // screen double as a "login" screen when reopened after logout
    // (MainMenuScreen), instead of the customer retyping everything.
    final store = DeviceActivationStore.instance;
    _nameController.text = store.contactName ?? '';
    _companyController.text = store.companyName ?? '';
    _phoneController.text = store.phone ?? '';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _companyController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _submitting = true);
    try {
      final outcome = await _repository.register(
        companyName: _companyController.text.trim(),
        contactName: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
      );
      await DeviceActivationStore.instance.setRegistrationId(outcome.id);
      await DeviceActivationStore.instance.setContactName(_nameController.text.trim());
      await DeviceActivationStore.instance.setCompanyName(_companyController.text.trim());
      await DeviceActivationStore.instance.setPhone(_phoneController.text.trim());
      if (!mounted) return;

      if (outcome.isActive && outcome.ip != null) {
        // Same customer reinstalling an already-active install — skip
        // the review wait entirely and log straight back in.
        await DeviceActivationStore.instance.setActivated(outcome.ip!);
        ConnectivityMonitor.instance.recheck();
        if (!mounted) return;
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => const SplashScreen()),
        );
      } else {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => PendingActivationScreen(deactivated: outcome.existing)),
        );
      }
    } on PhoneNumberInUseException catch (error) {
      if (mounted) await _showPhoneInUseDialog(error.message);
    } catch (error) {
      if (mounted) await showConnectionErrorDialog(context, error);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _showPhoneInUseDialog(String message) {
    return showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Phone Number Already Registered'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(gradient: AppColors.backgroundGradient),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: Column(
              children: [
                Container(
                  width: 84,
                  height: 84,
                  decoration: const BoxDecoration(
                    color: AppColors.brandRed,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: const Text(
                    'M',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 38),
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Welcome to\nMultiPro Software',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.black87, height: 1.25),
                ),
                const SizedBox(height: 12),
                Text(
                  "Experience the future of financial clarity. Let's personalize your workspace in a few seconds.",
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade600, height: 1.4),
                ),
                const SizedBox(height: 28),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 24,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _FieldLabel('LEGAL FULL NAME'),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _nameController,
                          textCapitalization: TextCapitalization.words,
                          decoration: _fieldDecoration(
                            hint: 'e.g. Alexander Hamilton',
                            icon: Icons.person_outline,
                          ),
                          validator: (value) =>
                              (value == null || value.trim().isEmpty) ? 'Please enter your full name' : null,
                        ),
                        const SizedBox(height: 18),
                        _FieldLabel('COMPANY NAME'),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _companyController,
                          textCapitalization: TextCapitalization.words,
                          decoration: _fieldDecoration(
                            hint: 'e.g. Acme Corp',
                            icon: Icons.apartment_outlined,
                          ),
                          validator: (value) =>
                              (value == null || value.trim().isEmpty) ? 'Please enter your company name' : null,
                        ),
                        const SizedBox(height: 18),
                        _FieldLabel('MOBILE NUMBER'),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _phoneController,
                          keyboardType: TextInputType.phone,
                          decoration: _fieldDecoration(
                            hint: '(555) 000-0000',
                            icon: Icons.phone_outlined,
                            prefixText: '+91',
                          ),
                          validator: (value) {
                            final digits = value?.trim() ?? '';
                            if (!RegExp(r'^\d{10}$').hasMatch(digits)) {
                              return 'Enter a valid 10-digit mobile number';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 24),
                        SizedBox(
                          height: 52,
                          child: ElevatedButton(
                            onPressed: _submitting ? null : _submit,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.black,
                              foregroundColor: Colors.white,
                              disabledBackgroundColor: Colors.black45,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            child: _submitting
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                  )
                                : const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text('Complete Profile', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                                      SizedBox(width: 8),
                                      Icon(Icons.arrow_forward, size: 18),
                                    ],
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text.rich(
                  TextSpan(
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                    children: const [
                      TextSpan(text: 'By continuing, you agree to our '),
                      TextSpan(text: 'Terms of Service', style: TextStyle(fontWeight: FontWeight.w700)),
                      TextSpan(text: ' and '),
                      TextSpan(text: 'Privacy Policy', style: TextStyle(fontWeight: FontWeight.w700)),
                      TextSpan(text: '.'),
                    ],
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _fieldDecoration({required String hint, required IconData icon, String? prefixText}) {
    // prefixIcon combined with prefix/prefixText is unreliable in
    // Flutter's InputDecorator (the text silently doesn't render) — when
    // both an icon and a prefix string are needed, combine them into one
    // widget in the single prefixIcon slot instead.
    final Widget prefixWidget = prefixText == null
        ? Icon(icon, color: Colors.grey.shade400, size: 20)
        : Padding(
            padding: const EdgeInsets.only(left: 12, right: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: Colors.grey.shade400, size: 20),
                const SizedBox(width: 8),
                Text(
                  prefixText,
                  style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.w600, fontSize: 14),
                ),
              ],
            ),
          );

    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
      prefixIcon: prefixWidget,
      filled: true,
      fillColor: Colors.grey.shade50,
      contentPadding: const EdgeInsets.symmetric(vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade200),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade200),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.brandRed),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.credit),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String text;

  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.5, color: Colors.grey.shade500),
    );
  }
}
