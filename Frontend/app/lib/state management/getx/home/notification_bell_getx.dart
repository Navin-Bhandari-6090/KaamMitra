import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:app/models/NewNotificationsModel.dart';
import 'package:app/models/NotificationsInfoModel.dart';
import 'package:app/web/common%20method/notification.dart';

/// Shared notification state for any screen: the bell, the unread count,
/// the message list, and mark-as-seen. All data comes from the API.
///
/// Use it with a tag:
///   Get.put(NotificationCenterGetx(), tag: tag)..init(email: e, jwtToken: t);
class NotificationCenterGetx extends GetxController {
  final RxList<NotificationsInfoModel> notifications =
      <NotificationsInfoModel>[].obs;
  final RxList<NewNotificationsModel> newStatuses =
      <NewNotificationsModel>[].obs;

  /// Bell state. hasNew == true means there is an unread notification.
  final RxBool hasNewFlag = false.obs;
  final RxInt newCountFlag = 0.obs;

  final RxBool isLoading = false.obs;
  final RxBool loadFailed = false.obs;

  String _email = '';
  String _jwtToken = '';
  Future<void>? _inFlight;

  bool get hasNew => hasNewFlag.value;
  int get newCount => newCountFlag.value;

  void init({required String email, required String jwtToken}) {
    _email = email;
    _jwtToken = jwtToken;
  }

  /// Loads status and messages from the API. If a load is already running,
  /// the caller waits for that load, so a refresh is never skipped.
  Future<void> loadAll(BuildContext context) {
    final Future<void>? running = _inFlight;
    if (running != null) return running;
    final Future<void> future =
    _loadAllNow(context).whenComplete(() => _inFlight = null);
    _inFlight = future;
    return future;
  }

  Future<void> _loadAllNow(BuildContext context) async {
    if (_email.isEmpty) {
      debugPrint('[Notifications] load skipped: email is empty');
      loadFailed.value = true;
      return;
    }
    isLoading.value = true;
    loadFailed.value = false;
    try {
      final int statusResult = await GetNewNotificationInfo(
        Email: _email,
        Current_User_JwtToken: _jwtToken,
        context: context,
      );
      if (statusResult == 1) {
        _applyStatuses(List<NewNotificationsModel>.from(NewNotificationsList));
      } else {
        loadFailed.value = true;
      }

      final int notifResult = await GetNotificationsInfo(
        Email: _email,
        Current_User_JwtToken: _jwtToken,
        context: context,
      );
      notifications.assignAll(NotificationsInfoList);
      if (notifResult != 1) loadFailed.value = true;
    } catch (e) {
      loadFailed.value = true;
      debugPrint('[Notifications] load error: $e');
    } finally {
      isLoading.value = false;
    }
  }

  /// Sets the bell from status rows. A row with status == true is unread.
  void _applyStatuses(List<NewNotificationsModel> rows) {
    int unread = 0;
    for (final NewNotificationsModel r in rows) {
      if (r.status == true) unread++;
    }
    newStatuses.assignAll(rows);
    newCountFlag.value = unread;
    hasNewFlag.value = unread > 0;
  }

  /// Bell tap (bookings behaviour): the bell turns normal at once, then the
  /// server is updated. If the update fails, the real state is reloaded.
  Future<void> openNotifications(BuildContext context) async {
    if (!hasNew || _email.isEmpty) return;
    newCountFlag.value = 0;
    hasNewFlag.value = false;

    int result = -1;
    try {
      result = await UpdateNewNotificationInfo(
        Email: _email,
        Current_User_JwtToken: _jwtToken,
        context: context,
      );
    } catch (e) {
      debugPrint('[Notifications] mark seen error: $e');
    }

    if (result != 1) {
      await loadAll(context);
    }
  }
}