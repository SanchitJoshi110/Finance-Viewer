import 'dart:async';

import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../theme/app_colors.dart';

/// Opens when the MultiPro logo on the Company Selection screen is tapped.
/// Just shows the installed build's version name and version code (the
/// pubspec `x.y.z+N` — see AppUpdateRepository, which compares this same
/// N against the server) so support can quickly confirm what a customer
/// has installed.
class VersionInfoScreen extends StatefulWidget {
  const VersionInfoScreen({super.key});

  @override
  State<VersionInfoScreen> createState() => _VersionInfoScreenState();
}

class _VersionInfoScreenState extends State<VersionInfoScreen> {
  // On web, PackageInfo.fromPlatform() fetches a version.json file over
  // HTTP with no timeout of its own — iOS's standalone home-screen PWA
  // mode has a known WebKit bug where a service-worker-intercepted fetch
  // can hang forever instead of failing, which showed up as this screen
  // spinning indefinitely. A timeout here guarantees it always resolves
  // one way or another.
  late Future<PackageInfo> _future = PackageInfo.fromPlatform().timeout(
    const Duration(seconds: 8),
    onTimeout: () => throw TimeoutException('Timed out reading version info'),
  );

  void _retry() {
    setState(() {
      _future = PackageInfo.fromPlatform().timeout(
        const Duration(seconds: 8),
        onTimeout: () => throw TimeoutException('Timed out reading version info'),
      );
    });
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
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 4, 16, 0),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back, color: Colors.black87),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Center(
                  child: FutureBuilder<PackageInfo>(
                    future: _future,
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.error_outline, color: Colors.grey.shade500, size: 32),
                            const SizedBox(height: 12),
                            Text(
                              'Could not load version info.',
                              style: TextStyle(color: Colors.grey.shade600),
                            ),
                            const SizedBox(height: 16),
                            TextButton(onPressed: _retry, child: const Text('Retry')),
                          ],
                        );
                      }
                      if (!snapshot.hasData) {
                        return const CircularProgressIndicator();
                      }
                      final info = snapshot.data!;
                      return Container(
                        margin: const EdgeInsets.symmetric(horizontal: 32),
                        padding: const EdgeInsets.all(28),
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
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 72,
                              height: 72,
                              decoration: const BoxDecoration(
                                color: AppColors.brandRed,
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              child: const Text(
                                'M',
                                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 32),
                              ),
                            ),
                            const SizedBox(height: 20),
                            const Text(
                              'MultiPro Software',
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
                            ),
                            const SizedBox(height: 24),
                            _InfoRow(label: 'Version', value: info.version),
                            const SizedBox(height: 14),
                            _InfoRow(label: 'Version Code', value: info.buildNumber),
                          ],
                        ),
                      );
                    },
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

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
        ),
        Text(
          value,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.black87),
        ),
      ],
    );
  }
}
