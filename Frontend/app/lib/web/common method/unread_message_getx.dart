import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;

import '../../constant/Server_Database.dart';
import '../../constant/variable.dart';
import 'Commmon_Method.dart';

// Holds the unread message total for the logged-in user.
// Permanent: one instance for the whole app. Only UnreadTotal changes,
// so only widgets wrapped in Obx rebuild.
class MessageNotificationGetx extends GetxController {
  static MessageNotificationGetx Ensure() {
    return Get.isRegistered<MessageNotificationGetx>()
        ? Get.find<MessageNotificationGetx>()
        : Get.put(MessageNotificationGetx(), permanent: true);
  }

  final RxInt UnreadTotal = 0.obs;

  String _jwtToken = '';
  bool _isRefreshing = false;

  void Init({required String JwtToken}) {
    _jwtToken = JwtToken;
  }

  // Fetches the unread total from the server.
  // silent = true: background refresh, no error toast for network problems.
  Future<int> RefreshUnread(BuildContext context, {bool silent = false}) async {
    if (_jwtToken.isEmpty || _isRefreshing) return -1;

    _isRefreshing = true;
    try {
      final http.Response response = await http
          .get(
        Uri.parse('${Backend_Server_Url}api/Chat/unreadmsgno'),
        headers: {
          'Authorization': 'Bearer $_jwtToken',
          'Content-Type': 'application/json',
        },
      )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final dynamic data = jsonDecode(response.body);

        if (data is Map<String, dynamic> && data['unreadCount'] is num) {
          UnreadTotal.value = (data['unreadCount'] as num).toInt();
          return 1;
        }

        if (!silent) Toast.Toastmsg('Invalid unread message response.');
        return -1;
      }

      if (response.statusCode == 401 ||
          response.statusCode == 403 ||
          response.statusCode == 404 ||
          response.statusCode == 506) {
        final String message = switch (response.statusCode) {
          401 => 'Your session has expired. Please login again.',
          403 => 'You are not authorized to access this account.',
          404 => 'User account not found. Please login again.',
          _ => 'Your account has been blocked. Please contact KaamMitra community.',
        };

        Toast.Toastmsg(message);
        Reset();
        if (context.mounted) await Logout(context: context);
        return -1;
      }

      if (!silent) {
        Toast.Toastmsg('Unable to load unread messages (${response.statusCode}).');
      }
      return -1;
    } catch (e) {
      if (!silent) Toast.Toastmsg('Unable to connect to server. Please try again.');
      return -1;
    } finally {
      _isRefreshing = false;
    }
  }

  // For pull-to-refresh and the refresh button.
  Future<void> Refresh(BuildContext context) async {
    await RefreshUnread(context);
  }

  // On logout.
  void Reset() {
    _jwtToken = '';
    UnreadTotal.value = 0;
  }
}