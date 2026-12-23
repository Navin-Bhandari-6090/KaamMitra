import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;

import '../../../constant/Server_Database.dart';
import '../../../models/BookingInfoModel.dart';
import '../../../models/NotificationsInfoModel.dart';
import '../../../web/authentication/Error_page.dart';
import '../../../web/common method/Commmon_Method.dart';
import '../../../web/common method/notification.dart';
import '../../../web/common widget/toast.dart';

/// UI + data state for UserBookingScreenUser. Owns every API call of the
/// booking screen.
class Userbookingscreengetx extends GetxController {
  // ============================================================
  // LOADING / ERROR STATE
  // ============================================================

  RxBool isLoading = false.obs;
  RxBool hasLoadError = false.obs;

  void setLoading(bool value) => isLoading.value = value;
  void setLoadError(bool value) => hasLoadError.value = value;

  // ============================================================
  // NOTIFICATION BELL STATE
  // hasNewNotification = true -> unread notification exists (red bell)
  // ============================================================

  RxBool hasNewNotification = false.obs;

  void setHasNewNotification(bool value) => hasNewNotification.value = value;

  // ============================================================
  // DATA LISTS
  // ============================================================

  /// Raw booking list filled by [getBookingInfo].
  final List<BookingInfoModel> _rawBookingInfoList = [];

  final RxList<BookingInfoModel> bookingInfoList = <BookingInfoModel>[].obs;
  final RxList<BookingInfoModel> displayedBookings = <BookingInfoModel>[].obs;
  final RxList<NotificationsInfoModel> notificationsInfoList =
      <NotificationsInfoModel>[].obs;

  void setBookingInfoList(List<BookingInfoModel> list) {
    try {
      bookingInfoList.assignAll(list);
      _applyBookingIdFilter();
    } catch (e) {
      bookingInfoList.clear();
      displayedBookings.clear();
    }
  }

  void setNotificationsInfoList(List<NotificationsInfoModel> list) {
    try {
      notificationsInfoList.assignAll(list);
    } catch (e) {
      notificationsInfoList.clear();
    }
  }

  void clearAll() {
    try {
      bookingInfoList.clear();
      displayedBookings.clear();
      notificationsInfoList.clear();
      searchText.value = "";
    } catch (e) {
      // ignore
    }
  }

  // ============================================================
  // LOAD ORCHESTRATION — the screen calls only this
  // ============================================================

  Future<void> loadEverything({
    required String email,
    required String jwtToken,
    required BuildContext context,
  }) async {
    try {
      setLoading(true);
      setLoadError(false);

      final results = await Future.wait([
        getBookingInfo(email: email, jwtToken: jwtToken, context: context),
        GetNotificationsInfo(
          Email: email,
          Current_User_JwtToken: jwtToken,
          context: context,
        ),
        GetNewNotificationInfo(
          Email: email,
          Current_User_JwtToken: jwtToken,
          context: context,
        ),
      ]);

      final bool anyFailed = results.any((r) => r != 1);

      setBookingInfoList(_rawBookingInfoList);
      setNotificationsInfoList(NotificationsInfoList);

      bool hasNew = false;
      for (final n in NewNotificationsList) {
        if ((n.status ?? false) == true) {
          hasNew = true;
          break;
        }
      }
      setHasNewNotification(hasNew);

      setLoadError(anyFailed && _rawBookingInfoList.isEmpty);
    } catch (e) {
      setLoadError(true);
      Toastget().Toastmsg("Couldn't load your bookings. Please try again.");
    } finally {
      setLoading(false);
    }
  }

  // ============================================================
  // BOOKING API (logic unchanged)
  // Returns: 1 success, 2 other status, 3 session end, 4 backend error,
  // 0 exception.
  // ============================================================

  Future<int> getBookingInfo({
    required String email,
    required String jwtToken,
    required BuildContext context,
  }) async {
    try {
      final Map<String, dynamic> userData = {"Email": email};
      const String url = Backend_Server_Url + "api/Booking/sendbookinginfouser";
      final response = await http.post(
        Uri.parse(url),
        headers: {
          "Content-Type": "application/json",
          'Authorization': 'Bearer $jwtToken',
        },
        body: json.encode(userData),
      );

      if (response.statusCode == 200) {
        final List<dynamic> responseData = jsonDecode(response.body);
        _rawBookingInfoList
          ..clear()
          ..addAll(
            responseData.map((data) => BookingInfoModel.fromJson(data)),
          );
        return 1;
      } else if (response.statusCode == 502) {
        _rawBookingInfoList.clear();
        await Clear_User_Data();
        await Random_token_Clear();
        if (context.mounted) {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (context) => ErrorPage()),
                (route) => false,
          );
        }
        Toastget().Toastmsg("Your register email don't match..");
        return 3;
      } else if (response.statusCode == 500) {
        _rawBookingInfoList.clear();
        return 4;
      } else if (response.statusCode == 501) {
        _rawBookingInfoList.clear();
        return 4;
      } else {
        _rawBookingInfoList.clear();
        return 2;
      }
    } catch (e) {
      _rawBookingInfoList.clear();
      return 0;
    }
  }

  // ============================================================
  // BELL — mark notifications as seen (optimistic UI, then API)
  // ============================================================

  Future<void> markNotificationsSeen({
    required String email,
    required String jwtToken,
    required BuildContext context,
  }) async {
    try {
      if (!hasNewNotification.value) return;
      setHasNewNotification(false);
      await UpdateNewNotificationInfo(
        Email: email,
        Current_User_JwtToken: jwtToken,
        context: context,
      );
    } catch (e) {
      // ignore
    }
  }

  // ============================================================
  // SEARCH
  // ============================================================

  RxString searchText = "".obs;
  RxBool isSearchFocused = false.obs;

  void setSearchFocused(bool value) => isSearchFocused.value = value;

  void changeSearchText(String value) {
    try {
      searchText.value = value;
      _applyBookingIdFilter();
    } catch (e) {
      // ignore
    }
  }

  // ============================================================
  // SORT + DATE FILTER
  // ============================================================

  /// true = newest first (default), false = oldest first.
  RxBool sortNewestFirst = true.obs;

  /// null = all dates. Otherwise only bookings created on this day.
  final Rxn<DateTime> selectedDate = Rxn<DateTime>();

  void setSortNewestFirst(bool value) {
    sortNewestFirst.value = value;
    _applyBookingIdFilter();
  }

  void setSelectedDate(DateTime? date) {
    selectedDate.value =
    date == null ? null : DateTime(date.year, date.month, date.day);
    _applyBookingIdFilter();
  }

  DateTime? _bookingLocalDate(BookingInfoModel b) {
    final String raw = (b.createdAt ?? '').trim();
    if (raw.isEmpty || raw.toLowerCase() == 'null') return null;
    return DateTime.tryParse(raw)?.toLocal();
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Single place that applies search, date filter and sort.
  void _applyBookingIdFilter() {
    try {
      final String query = searchText.value.trim().toLowerCase();
      final DateTime? day = selectedDate.value;

      final List<BookingInfoModel> result = bookingInfoList.where((b) {
        if (query.isNotEmpty) {
          final String bookIdStr = b.bookId?.toString().toLowerCase() ?? "";
          final String providerIdStr =
              b.providerNumber?.toString().toLowerCase() ?? "";
          if (!bookIdStr.contains(query) && !providerIdStr.contains(query)) {
            return false;
          }
        }
        if (day != null) {
          final DateTime? d = _bookingLocalDate(b);
          if (d == null || !_sameDay(d, day)) return false;
        }
        return true;
      }).toList();

      result.sort((a, b) {
        final DateTime? da = _bookingLocalDate(a);
        final DateTime? db = _bookingLocalDate(b);
        // Bookings without a valid date always go to the end.
        if (da == null && db == null) return 0;
        if (da == null) return 1;
        if (db == null) return -1;
        return sortNewestFirst.value ? db.compareTo(da) : da.compareTo(db);
      });

      displayedBookings.assignAll(result);
    } catch (e) {
      displayedBookings.assignAll(bookingInfoList);
    }
  }

  // ============================================================
  // CARD HOVER / PRESS STATE
  // ============================================================

  RxInt hoveredCardIndex = (-1).obs;
  RxInt pressedCardIndex = (-1).obs;

  void setHoveredCard(int index) => hoveredCardIndex.value = index;
  void clearHoveredCard() => hoveredCardIndex.value = -1;
  void setPressedCard(int index) => pressedCardIndex.value = index;
  void clearPressedCard() => pressedCardIndex.value = -1;
}