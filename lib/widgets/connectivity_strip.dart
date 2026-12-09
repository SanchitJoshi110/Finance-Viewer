import 'package:flutter/material.dart';
import '../services/connectivity_monitor.dart';
import '../theme/app_colors.dart';

/// A small floating strip — not a full-width banner — anchored a little
/// above the bottom edge of the screen, over whatever's currently shown.
/// Non-blocking: cached/offline data underneath stays fully usable, this
/// is purely an advisory. Driven by ConnectivityMonitor's state, so it
/// appears/clears on its own as connectivity changes.
class ConnectivityStrip extends StatelessWidget {
  const ConnectivityStrip({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ConnectivityState>(
      valueListenable: ConnectivityMonitor.instance.state,
      builder: (context, state, _) {
        if (state == ConnectivityState.ok) return const SizedBox.shrink();

        final message = state == ConnectivityState.noInternet
            ? "No internet connection — live data won't be fetched."
            : "Couldn't connect to SQL Server — live data won't be fetched.";

        return Positioned(
          left: 16,
          right: 16,
          bottom: 16,
          child: SafeArea(
            top: false,
            child: IgnorePointer(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Material(
                  color: AppColors.headerBackground,
                  borderRadius: BorderRadius.circular(14),
                  elevation: 8,
                  shadowColor: Colors.black.withValues(alpha: 0.4),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          state == ConnectivityState.noInternet ? Icons.wifi_off_rounded : Icons.cloud_off_outlined,
                          color: Colors.white,
                          size: 16,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            message,
                            style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
