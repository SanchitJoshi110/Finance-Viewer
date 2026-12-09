import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';

import '../models/app_update_info.dart';
import '../services/apk_download_service.dart';
import '../theme/app_colors.dart';

/// Shown instead of the normal app when SplashScreen finds a newer
/// Android release in version.json. Deliberately has no "later"/dismiss
/// path — the only way through is downloading and installing the update
/// (or force-quitting the app; it's asked again next launch either way,
/// per the "nag every cold start until they actually update" policy).
class UpdateRequiredScreen extends StatefulWidget {
  final AppUpdateInfo update;
  final ApkDownloadService? downloadService;

  const UpdateRequiredScreen({super.key, required this.update, this.downloadService});

  @override
  State<UpdateRequiredScreen> createState() => _UpdateRequiredScreenState();
}

enum _Stage { idle, downloading, installing, error }

class _UpdateRequiredScreenState extends State<UpdateRequiredScreen> {
  late final ApkDownloadService _downloadService = widget.downloadService ?? ApkDownloadService();

  _Stage _stage = _Stage.idle;
  double _progress = 0;
  String? _errorMessage;

  Future<void> _startUpdate() async {
    setState(() {
      _stage = _Stage.downloading;
      _progress = 0;
      _errorMessage = null;
    });

    try {
      final file = await _downloadService.download(
        widget.update.apkUrl,
        onProgress: (value) {
          if (mounted) setState(() => _progress = value);
        },
      );
      if (!mounted) return;

      setState(() => _stage = _Stage.installing);
      final result = await OpenFilex.open(file.path);
      if (!mounted) return;

      if (result.type != ResultType.done) {
        setState(() {
          _stage = _Stage.error;
          _errorMessage = result.message;
        });
      }
      // On success, Android's package installer takes over full-screen;
      // this screen is simply left behind and re-shown (now matching) the
      // next time the app is opened post-install.
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _stage = _Stage.error;
        _errorMessage = error.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(gradient: AppColors.backgroundGradient),
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: double.infinity,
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
                        children: [
                          Container(
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              color: AppColors.brandRed.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            alignment: Alignment.center,
                            child: const Icon(Icons.system_update_alt, color: AppColors.brandRed, size: 38),
                          ),
                          const SizedBox(height: 24),
                          const Text(
                            'Update Available',
                            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.black87),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'A new version (${widget.update.versionName}) of MultiProViewer is ready. '
                            'Please update to continue.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 13, color: Colors.grey.shade600, height: 1.4),
                          ),
                          if (widget.update.notes != null && widget.update.notes!.isNotEmpty) ...[
                            const SizedBox(height: 20),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "What's New",
                                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.grey.shade700),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    widget.update.notes!,
                                    style: TextStyle(fontSize: 13, color: Colors.grey.shade700, height: 1.4),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 20),
                          if (_stage == _Stage.downloading) ...[
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: _progress > 0 ? _progress : null,
                                minHeight: 8,
                                backgroundColor: Colors.grey.shade200,
                                valueColor: const AlwaysStoppedAnimation(AppColors.brandRed),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Downloading… ${(_progress * 100).clamp(0, 100).toStringAsFixed(0)}%',
                              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                            ),
                          ] else if (_stage == _Stage.installing) ...[
                            const SizedBox(
                              height: 24,
                              width: 24,
                              child: CircularProgressIndicator(strokeWidth: 2.5, color: AppColors.brandRed),
                            ),
                            const SizedBox(height: 10),
                            Text('Opening installer…', style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                          ] else ...[
                            if (_stage == _Stage.error) ...[
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: AppColors.credit.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  'Could not complete the update.${_errorMessage != null ? '\n$_errorMessage' : ''}',
                                  style: const TextStyle(fontSize: 12, color: AppColors.credit),
                                ),
                              ),
                              const SizedBox(height: 14),
                            ],
                            SizedBox(
                              width: double.infinity,
                              height: 52,
                              child: ElevatedButton(
                                onPressed: _startUpdate,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.black,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(Icons.download, size: 18),
                                    const SizedBox(width: 8),
                                    Text(
                                      _stage == _Stage.error ? 'Try Again' : 'Update Now',
                                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.circle, size: 4, color: Colors.grey.shade400),
                        const SizedBox(width: 8),
                        Text(
                          'MULTIPRO SOFTWARE',
                          style: TextStyle(fontSize: 11, letterSpacing: 1, color: Colors.grey.shade500),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
