import 'package:flutter/material.dart';
import 'screens/pending_activation_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/welcome_registration_screen.dart';
import 'services/connectivity_monitor.dart';
import 'services/device_activation_store.dart';
import 'widgets/connectivity_strip.dart';

void main() {
  runApp(const MultiProViewerApp());
}

class MultiProViewerApp extends StatelessWidget {
  const MultiProViewerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MultiProViewer',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      home: const AppLauncher(),
      // The connectivity strip floats above whatever screen is currently
      // shown, app-wide, instead of every screen having to host it
      // individually — see ConnectivityMonitor/ConnectivityStrip.
      builder: (context, child) {
        return Stack(
          children: [
            ?child,
            const ConnectivityStrip(),
          ],
        );
      },
    );
  }
}

/// Decides where the app actually starts, based on this installation's
/// registration/activation state (DeviceActivationStore):
///   - Never registered -> WelcomeRegistrationScreen (the very first
///     screen a fresh install ever sees).
///   - Registered but not yet activated -> PendingActivationScreen,
///     which checks activation status itself on every launch. Shows the
///     red "deactivated" variant instead of the generic first-time one if
///     this device was active before (a previously-assigned SQL Server
///     host is the signal for that).
///   - Already activated (cached from a previous launch) -> SplashScreen,
///     which re-verifies with the server before proceeding (falling back
///     to this cached state if the check can't be reached) so a remote
///     deactivation actually takes effect.
class AppLauncher extends StatefulWidget {
  const AppLauncher({super.key});

  @override
  State<AppLauncher> createState() => _AppLauncherState();
}

class _AppLauncherState extends State<AppLauncher> {
  late final Future<void> _loaded = _initialize();

  Future<void> _initialize() async {
    await DeviceActivationStore.instance.load();
    // Started only after the store has loaded, so the very first
    // connectivity check already sees a real sqlServerHost if one is
    // assigned to this device.
    ConnectivityMonitor.instance.start();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _loaded,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        final store = DeviceActivationStore.instance;
        if (store.registrationId == null) {
          return const WelcomeRegistrationScreen();
        }
        if (!store.isActive) {
          return PendingActivationScreen(
            deactivated: store.sqlServerHost != null && !store.deviceMismatch,
            deviceMismatch: store.deviceMismatch,
          );
        }
        return const SplashScreen();
      },
    );
  }
}
