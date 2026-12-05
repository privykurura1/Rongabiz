import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:in_app_update/in_app_update.dart';

/// Google Play in-app updates (Android only).
///
/// Strategy:
/// - High-priority releases (priority >= [immediatePriority], set when you
///   publish via the Play Developer API) use an IMMEDIATE, full-screen update.
/// - Everything else uses a FLEXIBLE update: it downloads in the background
///   and the user taps "Restart" when ready.
///
/// Note: in-app updates only work when the app was installed from Google
/// Play. Builds installed with `flutter run` will not find updates.
class UpdateService {
  static const int immediatePriority = 4;

  bool _checking = false;
  bool _promptedThisSession = false;

  bool get _supported => !kIsWeb && Platform.isAndroid;

  /// Checks Google Play for an update.
  ///
  /// [onFlexibleDownloaded] is called when a flexible update has finished
  /// downloading and is ready to install (show a "Restart" prompt).
  ///
  /// When [resumeOnly] is true (app returned to foreground), this only
  /// resumes work already in progress and does not prompt again.
  Future<void> check({
    required VoidCallback onFlexibleDownloaded,
    bool resumeOnly = false,
  }) async {
    if (!_supported || _checking) return;
    _checking = true;

    try {
      final info = await InAppUpdate.checkForUpdate();

      // A flexible update finished downloading while the app was
      // in the background: offer the restart.
      if (info.installStatus == InstallStatus.downloaded) {
        onFlexibleDownloaded();
        return;
      }

      // An immediate update was interrupted: Google requires resuming it.
      if (info.updateAvailability ==
          UpdateAvailability.developerTriggeredUpdateInProgress) {
        await InAppUpdate.performImmediateUpdate();
        return;
      }

      if (resumeOnly || _promptedThisSession) return;
      if (info.updateAvailability != UpdateAvailability.updateAvailable) {
        return;
      }

      _promptedThisSession = true;

      final highPriority = info.updatePriority >= immediatePriority;

      if (highPriority && info.immediateUpdateAllowed) {
        await InAppUpdate.performImmediateUpdate();
        return;
      }

      if (info.flexibleUpdateAllowed) {
        final result = await InAppUpdate.startFlexibleUpdate();
        if (result == AppUpdateResult.success) {
          onFlexibleDownloaded();
        }
        return;
      }

      // Fallback: only immediate is allowed.
      if (info.immediateUpdateAllowed) {
        await InAppUpdate.performImmediateUpdate();
      }
    } catch (e) {
      // Common when not installed from Play (e.g. flutter run builds).
      debugPrint('In-app update check skipped: $e');
    } finally {
      _checking = false;
    }
  }

  /// Installs a downloaded flexible update. The app restarts.
  Future<void> completeFlexibleUpdate() async {
    if (!_supported) return;
    try {
      await InAppUpdate.completeFlexibleUpdate();
    } catch (e) {
      debugPrint('Completing flexible update failed: $e');
    }
  }
}
