import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';
import 'package:http/http.dart' as http;

import 'package:app/constant/Server_Database.dart';
import 'package:app/models/AdvertisementInfoModel.dart';
import 'package:app/web/common%20method/Commmon_Method.dart';

import 'package:app/web/common%20method/unread_message_getx.dart';
import 'package:app/web/communi_services/services.dart';

import '../../../constant/variable.dart';
import 'notification_bell_getx.dart';

/// Home screen state for advertisements and API calls. The UI reads these
/// through Obx, so no setState is needed anywhere.
/// Notifications and the message icon are handled by the shared controllers.
class HomeScrnGetx extends GetxController {
  // ---------------------------------------------------------------------------
  // STATE
  // ---------------------------------------------------------------------------
  final RxBool isLoadingAds = false.obs;
  final RxBool adsFailed = false.obs;
  final RxList<AdvertisementInfoModel> advertisements =
      <AdvertisementInfoModel>[].obs;

  /// Search text, matched against advertisement ID and title.
  final RxString searchQuery = ''.obs;

  /// Index inside the filtered list.
  final RxInt adIndex = 0.obs;

  /// True when the current advertisement should play its video instead of
  /// the photo (only used when both photo and video exist).
  final RxBool showVideo = false.obs;

  final PageController pageController = PageController();
  final TextEditingController searchCtrl = TextEditingController();
  String _jwt = '';
  Future<void>? _adsInFlight;

  /// Refresh state, shown in the UI.
  final RxBool isRefreshing = false.obs;
  final RxBool refreshFailed = false.obs;
  final Rxn<DateTime> lastUpdated = Rxn<DateTime>();

  // ---------------------------------------------------------------------------
  // SEARCH / FILTER
  // ---------------------------------------------------------------------------
  /// Advertisements matching the search text (ID or title). Empty search
  /// returns everything.
  List<AdvertisementInfoModel> get filteredAds {
    final String q = searchQuery.value.trim().toLowerCase();
    if (q.isEmpty) return advertisements.toList();
    return advertisements.where((ad) {
      final String id = idText(ad).toLowerCase();
      final String title = (ad.tittle ?? '').toLowerCase();
      return id.contains(q) || title.contains(q);
    }).toList();
  }

  /// Advertisement ID as text. Whole numbers show without ".0".
  static String idText(AdvertisementInfoModel ad) {
    final num? n = ad.advertisementId;
    if (n == null) return '';
    return n % 1 == 0 ? n.toInt().toString() : n.toString();
  }

  void setQuery(String value) {
    searchQuery.value = value;
    adIndex.value = 0;
    showVideo.value = false;
    _jumpToStart();
  }

  void clearSearch() {
    searchCtrl.clear();
    setQuery('');
  }

  void _jumpToStart() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      try {
        if (pageController.hasClients) pageController.jumpToPage(0);
      } catch (e) {
        debugPrint('[Home] jump error: $e');
      }
    });
  }

  // ---------------------------------------------------------------------------
  // NAVIGATION
  // ---------------------------------------------------------------------------
  void onAdPageChanged(int index) {
    adIndex.value = index;
    showVideo.value = false;
  }

  void next() {
    try {
      final int len = filteredAds.length;
      if (len < 2 || !pageController.hasClients) return;
      pageController.animateToPage(
        (adIndex.value + 1) % len,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
      );
    } catch (e) {
      debugPrint('[Home] next error: $e');
    }
  }

  void previous() {
    try {
      final int len = filteredAds.length;
      if (len < 2 || !pageController.hasClients) return;
      pageController.animateToPage(
        (adIndex.value - 1 + len) % len,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
      );
    } catch (e) {
      debugPrint('[Home] previous error: $e');
    }
  }

  // ---------------------------------------------------------------------------
  // INIT / LIFECYCLE
  // ---------------------------------------------------------------------------
  void init({
    required BuildContext context,
    required bool userLogin,
    required String jwt,
  }) {
    _jwt = jwt;
    try {
      _verifyJwt(context, member: userLogin);
      if (userLogin) {
        connectSignalR();
        loadAds(context);
      }
    } catch (e) {
      debugPrint('[Home] init error: $e');
    }
  }

  void _verifyJwt(BuildContext context, {required bool member}) {
    try {
      if (member) {
        Provider_User_Jwt_Verify(Jwt_Token: _jwt, context: context);
      } else {
        Random_Jwt_Verify(Jwt_Token: _jwt, context: context);
      }
    } catch (e) {
      debugPrint('[Home] jwt verify error: $e');
    }
  }

  @override
  void onClose() {
    pageController.dispose();
    searchCtrl.dispose();
    super.onClose();
  }

  // ---------------------------------------------------------------------------
  // SIGNALR
  // ---------------------------------------------------------------------------
  Future<void> connectSignalR() async {
    try {
      final box = Hive.box('User_Data');
      final String token = box.get('jwt_token', defaultValue: '').toString();
      if (token.isEmpty) {
        debugPrint('[Home] SignalR: JWT token is missing.');
        return;
      }
      final SignalRService signal = Get.isRegistered<SignalRService>()
          ? Get.find<SignalRService>()
          : Get.put(SignalRService(), permanent: true);
      await signal.ConnectSignalR(User_JwtToken: token);
    } catch (e) {
      debugPrint('[Home] SignalR error: $e');
    }
  }

  // ---------------------------------------------------------------------------
  // ADVERTISEMENTS
  // ---------------------------------------------------------------------------
  Future<void> loadAds(BuildContext context) {
    final Future<void>? running = _adsInFlight;
    if (running != null) return running;
    final Future<void> future =
    _loadAdsNow(context).whenComplete(() => _adsInFlight = null);
    _adsInFlight = future;
    return future;
  }

  Future<void> _loadAdsNow(BuildContext context) async {
    isLoadingAds.value = true;
    adsFailed.value = false;
    try {
      const String url =
          Backend_Server_Url + "api/Home/getalladvertisementinfos";
      final response = await http.get(
        Uri.parse(url),
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $_jwt",
        },
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body) as List<dynamic>;
        final List<AdvertisementInfoModel> parsed = [];
        for (final dynamic json in data) {
          try {
            parsed.add(AdvertisementInfoModel.fromJson(json));
          } catch (e) {
            debugPrint('[Home] skipped bad advertisement: $e');
          }
        }
        advertisements.assignAll(parsed);
        adIndex.value = 0;
        showVideo.value = false;
        _jumpToStart();
      } else if (response.statusCode == 401) {
        Toast.Toastmsg("Unauthorized access.");
        await Logout(context: context);
      } else if (response.statusCode == 506) {
        Toast.Toastmsg(
          "You have been blocked by the system. Please contact the KaamMitra community.",
        );
        await Logout(context: context);
      } else {
        adsFailed.value = true;
      }
    } catch (e) {
      adsFailed.value = true;
      debugPrint('[Home] ads error: $e');
    } finally {
      isLoadingAds.value = false;
    }
  }

  // ---------------------------------------------------------------------------
  // CHAT
  // ---------------------------------------------------------------------------
  // ---------------------------------------------------------------------------
  // REFRESH: reloads everything from the API and reports the result
  // ---------------------------------------------------------------------------
  /// Reloads advertisements, notification status and messages, and the
  /// message icon's unread count. Sets [isRefreshing], [refreshFailed] and
  /// [lastUpdated] so the UI can show what happened.
  Future<void> refreshAll(
      BuildContext context,
      NotificationCenterGetx notifications,
      ) async {
    if (isRefreshing.value) return;
    isRefreshing.value = true;
    refreshFailed.value = false;
    try {
      await Future.wait([
        loadAds(context),
        notifications.loadAll(context),
        MessageNotificationGetx.Ensure().Refresh(context),
      ]);
      refreshFailed.value = adsFailed.value || notifications.loadFailed.value;
      lastUpdated.value = DateTime.now();
    } catch (e) {
      refreshFailed.value = true;
      debugPrint('[Home] refresh error: $e');
    } finally {
      isRefreshing.value = false;
    }
  }

  /// Reads the stored user number. Returns null when it is missing.
  Future<int?> readUserNumber() async {
    try {
      final box = await Hive.openBox('User_Data');
      return int.tryParse("${box.get('user_number') ?? ''}");
    } catch (e) {
      debugPrint('[Home] user number error: $e');
      return null;
    }
  }

  // ---------------------------------------------------------------------------
  // CONFIRM DIALOG (use before any add, update or delete on the database)
  // ---------------------------------------------------------------------------
  Future<bool> confirmAction({
    required String title,
    required String message,
    String confirmText = 'Confirm',
    String cancelText = 'Cancel',
  }) async {
    final bool? result = await Get.dialog<bool>(
      AlertDialog(
        backgroundColor: const Color(0xFF162E22),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Color(0xFF234232)),
        ),
        title: Text(
          title,
          style: const TextStyle(
            color: Color(0xFFE6F4EA),
            fontWeight: FontWeight.w800,
          ),
        ),
        content: Text(
          message,
          style: const TextStyle(color: Color(0xFF9AA8A0), height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: Text(cancelText,
                style: const TextStyle(color: Color(0xFF9AA8A0))),
          ),
          FilledButton(
            style:
            FilledButton.styleFrom(backgroundColor: const Color(0xFF22C55E)),
            onPressed: () => Get.back(result: true),
            child: Text(confirmText),
          ),
        ],
      ),
    );
    return result ?? false;
  }
}