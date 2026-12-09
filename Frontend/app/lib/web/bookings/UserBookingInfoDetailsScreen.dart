import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show ImageFilter;
import 'package:app/web/bookings/view_book_file.dart';
import 'package:app/web/bookings/view_book_video.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:velocity_x/velocity_x.dart';
import '../../constant/Server_Database.dart';
import '../../constant/variable.dart';
import '../../models/BookingInfoModel.dart';
import '../../state management/getx/booking/user_booking_details_getx.dart';
import '../common method/Commmon_Method.dart';

// Palette: Dark Forest / Emerald Glow
class _C {
  static const Color bg = Color(0xFF0F1F17);
  static const Color surface = Color(0xFF162E22);
  static const Color bar = Color(0xFF12261C);
  static const Color text = Color(0xFFE6F4EA);
  static const Color muted = Color(0xFF8A9A90);
  static const Color accent = Color(0xFF22C55E);
  static const Color mint = Color(0xFF34D399);
  static const Color border = Color(0xFF234232);
  static const Color warn = Color(0xFFFBBF24);
  static const Color frame = Color(0xFF0B1711);
}

// Screen
class Userbookinginfodetailsscreen extends StatefulWidget {
  final String Current_User_Email;
  final String Current_User_JwtToken;
  final String Current_User_Role;
  final List<BookingInfoModel> BookingInfoListInfo;

  Userbookinginfodetailsscreen(
      {super.key,
        required this.Current_User_Email,
        required this.Current_User_JwtToken,
        required this.Current_User_Role,
        required this.BookingInfoListInfo});

  @override
  State<Userbookinginfodetailsscreen> createState() =>
      _UserbookinginfodetailsscreenState();
}

class _UserbookinginfodetailsscreenState
    extends State<Userbookinginfodetailsscreen> {
  final RatingValueCont = TextEditingController();

  late final UserBookingDetailsGetx c;
  final String _tag = UniqueKey().toString();

  @override
  void initState() {
    super.initState();
    c = Get.put(UserBookingDetailsGetx(), tag: _tag);
    // Start from the passed data; afterwards c.booking (API refreshed) drives the UI.
    c.init(
      bookings: widget.BookingInfoListInfo,
      email: widget.Current_User_Email,
      jwt: widget.Current_User_JwtToken,
    );
    c.verifyJwt(context);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      c.fetchPhoto(context);
      c.fetchQr(context);
    });
  }

  @override
  void dispose() {
    try {
    ClearFilesValues();
    } catch (_) {}
    try {
      RatingValueCont.dispose();
    } catch (_) {}
    try {
      Get.delete<UserBookingDetailsGetx>(tag: _tag);
    } catch (_) {}
    super.dispose();
  }

  // Actions: validate -> confirm -> controller call -> UI rebuilds from c.booking
  Future<void> _onSubmitRating() async {
    if (c.busyKey.value.isNotEmpty) return;
    try {
      final b = c.booking.value;
      if (b == null ||
          b.bookId == null ||
          b.providerEmail == null ||
          b.serviceName == null) {
        Toast.Toastmsg("No booking data available.");
        return;
      }

      final int? RtaingValue = int.tryParse(RatingValueCont.text.trim());

      if (RtaingValue == null || RtaingValue <= 0 || RtaingValue >= 11) {
        Toast.Toastmsg("Enter rating value from 1-10.");
        return;
      }

      if (RatingValueCont.text.trim().isEmptyOrNull) {
        Toast.Toastmsg("Enter rating value from 1-10.");
        return;
      }

      final bool ok = await _confirm(
        title: "Submit rating?",
        message:
        "Your rating of $RtaingValue / 10 for \"${b.serviceName}\" will be saved.",
        confirmLabel: "Submit",
        icon: Icons.star_rounded,
      );
      if (!ok || !mounted) return;

      final bool saved = await c.submitRating(context, RtaingValue);
      if (saved) RatingValueCont.clear();
    } catch (_) {}
  }

  Future<void> _onApproval() async {
    if (c.busyKey.value.isNotEmpty) return;
    try {
      final b = c.booking.value;
      if (b == null || b.bookId == null || b.providerNumber == null) {
        Toast.Toastmsg("No booking data available.");
        return;
      }

      // Approval can be switched any number of times.
      final bool cur = c.userApproval.value == true;
      final bool ok = await _confirm(
        title: "Change approval status?",
        message:
        "Your approval for booking #${_n(b.bookId)} will change to \"${cur ? 'Not approved' : 'Approved'}\" and the provider will be notified.",
        confirmLabel: "Confirm",
        icon: Icons.check_circle_outline_rounded,
      );
      if (!ok || !mounted) return;

      await c.toggleApproval(context);
    } catch (_) {}
  }

  Future<void> _onTaskComplete() async {
    if (c.busyKey.value.isNotEmpty) return;
    try {
      final b = c.booking.value;
      if (b == null || b.bookId == null || b.providerNumber == null) {
        Toast.Toastmsg("No booking data available.");
        return;
      }

      final bool ok = await _confirm(
        title: "Change task complete status?",
        message:
        "Only confirm if the task for booking #${_n(b.bookId)} is finished. The provider will be notified.",
        confirmLabel: "Confirm",
        icon: Icons.done_all_rounded,
      );
      if (!ok || !mounted) return;

      await c.completeTask(context);
    } catch (_) {}
  }

  Future<void> _onPickPhoto() async {
    try {
      int PhotoResult = await change_photo_cont_getx.pickImage();
      if (PhotoResult == 1) {
        Toast.Toastmsg("Pick photo success.");
      } else if (PhotoResult == 2) {
        Toast.Toastmsg("Only $PhotoExtension format accepted.");
      } else if (PhotoResult == 5) {
        Toast.Toastmsg(
            "Image is larger than $PhotoSize.Please compressed and upload..");
      } else {
        Toast.Toastmsg("Pick photo fail.");
      }
    } catch (_) {}
  }

  Future<void> _onUploadPhoto() async {
    if (c.busyKey.value.isNotEmpty) return;
    try {
      final b = c.booking.value;
      if (b == null || b.bookId == null || b.providerNumber == null) {
        Toast.Toastmsg("No booking data available.");
        return;
      }

      if (change_photo_cont_getx.imageBytes.value == null) {
        Toast.Toastmsg("Please pick advance payment photo.");
        return;
      }

      final bool ok = await _confirm(
        title: "Upload payment photo?",
        message:
        "The selected photo will be uploaded as the advance payment proof for booking #${_n(b.bookId)} and the provider will be notified.",
        confirmLabel: "Upload",
        icon: Icons.cloud_upload_rounded,
      );
      if (!ok || !mounted) return;

      final bool saved = await c.uploadPhoto(
        context,
        bytes: change_photo_cont_getx.imageBytes.value!,
        extension: change_photo_cont_getx.imageExtension.value!,
      );
      if (saved) {
        // Clear the picked (now uploaded) photo.
        change_photo_cont_getx.imageBytes.value = null;
        change_photo_cont_getx.imageExtension.value = "";
        change_photo_cont_getx.imagePath.value = "";
      }
    } catch (_) {}
  }

  void _openFile(BookingInfoModel b) {
    try {
      if (b.bookingFile.isEmptyOrNull) {
        Toast.Toastmsg("No file available.");
        return;
      }
      Navigator.push(
          context,
          MaterialPageRoute(
              builder: (context) => ViewBookFile(
                Current_User_JwtToken: widget.Current_User_JwtToken,
                FilePath: b.bookingFile!,
              )));
    } catch (_) {}
  }

  void _openVideo(BookingInfoModel b) {
    try {
      if (b.bookingVideo.isEmptyOrNull) {
        Toast.Toastmsg("No video available.");
        return;
      }
      Navigator.push(
          context,
          MaterialPageRoute(
              builder: (context) => ViewBookVideo(
                Current_User_JwtToken: widget.Current_User_JwtToken,
                VideoPath: b.bookingVideo!,
              )));
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _C.bg,
      appBar: AppBar(
        backgroundColor: _C.bar,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        automaticallyImplyLeading: false,
        centerTitle: true,
        leadingWidth: 64,
        leading: Center(
          child: Tooltip(
            message: "Back",
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => Navigator.of(context).maybePop(),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _C.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _C.text, width: 1.4),
                ),
                child: const Icon(Icons.arrow_back, color: _C.text, size: 20),
              ),
            ),
          ),
        ),
        title: const Text(
          "Booking Details",
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
              color: _C.text, fontSize: 18, fontWeight: FontWeight.w700),
        ),
        actions: [
          Tooltip(
            message: "Refresh",
            child: IconButton(
              onPressed: () => c.refreshAll(context, silent: false),
              icon: const Icon(Icons.refresh_rounded, color: _C.mint),
            ),
          ),
          const SizedBox(width: 6),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(2),
          child: Obx(() => c.isRefreshing.value
              ? const SizedBox(
              height: 2,
              child: LinearProgressIndicator(
                  color: _C.mint, backgroundColor: _C.border))
              : Container(height: 2, color: _C.border)),
        ),
      ),
      body: Stack(
        children: [
          const Positioned.fill(
              child: IgnorePointer(child: _AmbientBackground())),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, box) {
                final double w = box.maxWidth;
                final double hPad =
                w >= 1100 ? (w - 1100) / 2 : (w >= 700 ? 24.0 : 14.0);
                final bool wide = w >= 980;

                // Obx builders run synchronously, so every c.* read inside is tracked.
                final Widget body = Obx(() {
                  final BookingInfoModel? b = c.booking.value;
                  if (b == null) {
                    return const _EmptyState(text: "No booking data available.");
                  }
                  final Widget details = _Entrance(
                    index: 0,
                    child: _SectionCard(
                      icon: Icons.info_outline_rounded,
                      title: "Booking Details",
                      subtitle: "Everything about this booking at a glance.",
                      child: _buildBookingInfoSection(b),
                    ),
                  );

                  final List<Widget> others = [
                    _Entrance(
                      index: 1,
                      child: _SectionCard(
                        icon: Icons.star_rate_rounded,
                        title: "Rate this service",
                        subtitle: "Share feedback from 1 to 10.",
                        child: _buildRatingSection(),
                      ),
                    ),
                    _Entrance(
                      index: 2,
                      child: _SectionCard(
                        icon: Icons.verified_rounded,
                        title: "Booking Approval",
                        subtitle: "Approve or withdraw your approval any time.",
                        child: _buildApprovalSection(),
                      ),
                    ),
                    _Entrance(
                      index: 3,
                      child: _SectionCard(
                        icon: Icons.task_alt_rounded,
                        title: "Task Completion",
                        subtitle: "Let the provider know the task is done.",
                        child: _buildTaskCompleteSection(),
                      ),
                    ),
                    _Entrance(
                      index: 4,
                      child: _SectionCard(
                        icon: Icons.photo_library_rounded,
                        title: "Advance Payment Photo Examples",
                        subtitle:
                        "Your advance payment photo should look like these.",
                        child: _buildExamplesSection(),
                      ),
                    ),
                    _Entrance(
                      index: 6,
                      child: _SectionCard(
                        icon: Icons.qr_code_2_rounded,
                        title: "Advance Payment QR Code",
                        subtitle: "Scan to pay the service provider.",
                        child: _buildQrPreview(b),
                      ),
                    ),
                    _Entrance(
                      index: 5,
                      child: _SectionCard(
                        icon: Icons.receipt_long_rounded,
                        title: "Advance Payment Photo",
                        subtitle: "Upload proof of your advance payment.",
                        child: _buildAdvancePaymentUploadSection(b),
                      ),
                    ),
                  ];

                  if (wide) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 5, child: details),
                        const SizedBox(width: 18),
                        Expanded(
                            flex: 5,
                            child: Column(children: _spaced(others, 16))),
                      ],
                    );
                  }
                  return Column(children: _spaced([details, ...others], 16));
                });

                return SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics()),
                  keyboardDismissBehavior:
                  ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: EdgeInsets.fromLTRB(hPad, 22, hPad, 40),
                  child: Column(
                    children: [
                      Obx(() => _buildHeader(c.booking.value)),
                      const SizedBox(height: 22),
                      body,
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _spaced(List<Widget> items, double gap) {
    final List<Widget> out = [];
    for (int i = 0; i < items.length; i++) {
      if (i != 0) out.add(SizedBox(height: gap));
      out.add(items[i]);
    }
    return out;
  }

  // Header (reactive chips)
  Widget _buildHeader(BookingInfoModel? b) {
    final bool? appr = c.userApproval.value;
    final bool? done = c.userTaskComplete.value;
    return Column(
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.0, end: 1.0),
          duration: const Duration(milliseconds: 900),
          curve: Curves.elasticOut,
          builder: (context, v, child) =>
              Transform.scale(scale: 0.7 + (0.3 * v), child: child),
          child: Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [_C.accent, _C.mint],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                    color: _C.accent.withOpacity(.4),
                    blurRadius: 20,
                    spreadRadius: 1),
              ],
            ),
            child: const Icon(Icons.event_note_rounded, color: _C.bg, size: 30),
          ),
        ),
        const SizedBox(height: 14),
        const Text("Manage Your Booking",
            textAlign: TextAlign.center,
            style: TextStyle(
                color: _C.text, fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        const Text(
          "Rate, approve, complete and upload payment proof — all in one place.",
          textAlign: TextAlign.center,
          style: TextStyle(color: _C.muted, fontSize: 13, height: 1.4),
        ),
        if (b != null) ...[
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              _Chip(
                  icon: Icons.tag_rounded,
                  text: "Booking #${_n(b.bookId) ?? '—'}"),
              _Chip(
                icon: appr == true
                    ? Icons.check_circle_rounded
                    : Icons.hourglass_empty_rounded,
                text: appr == true ? "Approved" : "Approval pending",
                color: appr == true ? _C.mint : _C.warn,
              ),
              _Chip(
                icon: done == true
                    ? Icons.task_alt_rounded
                    : Icons.hourglass_empty_rounded,
                text: done == true ? "Task completed" : "Task pending",
                color: done == true ? _C.mint : _C.warn,
              ),
            ],
          ),
        ],
      ],
    );
  }

  // Booking details: every field; missing data shows "No data available"
  Widget _buildBookingInfoSection(BookingInfoModel b)
  {




    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _InfoGroup(title: "Service", icon: Icons.handyman_rounded, children: [
          _InfoTile(Icons.design_services_rounded, "Service name",
              _s(b.serviceName)),
          _InfoTile(Icons.tag_rounded, "Booking ID", _n(b.bookId)),
          _InfoTile(Icons.straighten_rounded, "Distance",
              b.distance == null ? null : "${_n(b.distance)} km"),
          _InfoTile(Icons.schedule_rounded, "Created at", _d(b.createdAt)),
        ]),
        _InfoGroup(
            title: "Schedule & Payment",
            icon: Icons.payments_rounded,
            children: [
              _InfoTile(
                  Icons.play_arrow_rounded, "Start date", _d(b.startDate)),
              _InfoTile(Icons.stop_rounded, "End date", _d(b.endDate)),
              _InfoTile(Icons.account_balance_wallet_rounded,
                  "Advance payment amount", _n(b.advancePaymentAmount)),
              _StatusTile("Advance payment required", b.requiredAdvancePayment),
            ]),
        _InfoGroup(title: "Rating", icon: Icons.star_rounded, children: [
          _RatingTile(
              label: "Your rating for this service", value: c.ratingValue.value),
        ]),
        _InfoGroup(title: "Status", icon: Icons.fact_check_rounded, children: [
          _StatusTile("Provider approval", b.providerApprovalStatus),
          _StatusTile("Your approval", c.userApproval.value),
          _StatusTile("Provider task complete", b.providerTaskCompleteStatus),
          _StatusTile("Your task complete", c.userTaskComplete.value),
        ]),
        _InfoGroup(
            title: "User details",
            icon: Icons.person_rounded,
            children: [
              _InfoTile(Icons.tag_rounded, "Contact number", _n(b.userNumber)),
              _InfoTile(
                  Icons.phone_rounded, "Phone number", _s(b.userPhoneNumber)),
              _InfoTile(
                  Icons.location_on_rounded, "Address", _s(b.userAddress)),



              Expanded(
                child: Text("User current location.",
                    style: const TextStyle(color: _C.muted, fontSize: 12.5
                    )
                ),
              ),

              _LocationTile(
                label: "Latitude,Longitude",
                lat: b.userLatitude,
                lon: b.userLongitude,
              ),


              _InfoTile(Icons.notes_rounded, "Booking description",
                  _s(b.userBookingDescription)),
            ]),
        _InfoGroup(
            title: "Provider details",
            icon: Icons.engineering_rounded,
            children: [
              _InfoTile(
                  Icons.tag_rounded, "Contact number", _n(b.providerNumber)),
              _InfoTile(Icons.phone_rounded, "Phone number",
                  _s(b.providerPhoneNumber)),
              _InfoTile(
                  Icons.location_on_rounded, "Address", _s(b.providerAddress)),


              Expanded(
                child: Text("Provider current location.",
                    style: const TextStyle(color: _C.muted, fontSize: 12.5
                    )
                ),
              ),

              _LocationTile(
                label: "Latitude,Longitude",
                lat: b.providerLatitude,
                lon: b.providerLongitude,
              ),

              _InfoTile(Icons.notes_rounded, "Booking description",
                  _s(b.providerBookingDescription)),
            ]),
        LayoutBuilder(builder: (context, box) {
          final fileBtn = _GradientButton(
            outlined: true,
            label: "View file(${b.bookingFile.isEmptyOrNull ? "Not present":"Present"})",
            icon: Icons.attach_file_rounded,
            onTap: () => _openFile(b),
          );
          final videoBtn = _GradientButton(
            outlined: true,
            label: "View video(${b.bookingVideo.isEmptyOrNull ? "Not present":"Present"})",
            icon: Icons.play_circle_outline_rounded,
            onTap: () => _openVideo(b),
          );
          if (box.maxWidth >= 420) {
            return Row(children: [
              Expanded(child: fileBtn),
              const SizedBox(width: 10),
              Expanded(child: videoBtn),
            ]);
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [fileBtn, const SizedBox(height: 10), videoBtn],
          );
        }),
      ],
    );
  }

  // Rating
  Widget _buildRatingSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Obx(() =>
            _RatingTile(label: "Current rating", value: c.ratingValue.value)),
        const SizedBox(height: 14),
        // Quick-pick circles 1..10 only fill the text box.
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: RatingValueCont,
          builder: (context, v, _) {
            final String cur = v.text.trim();
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                for (int i = 1; i <= 10; i++)
                  InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () {
                      RatingValueCont.text = "$i";
                      RatingValueCont.selection = TextSelection.collapsed(
                          offset: RatingValueCont.text.length);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: 38,
                      height: 38,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: cur == "$i"
                            ? const LinearGradient(colors: [_C.accent, _C.mint])
                            : null,
                        color: cur == "$i" ? null : _C.bar,
                        border: Border.all(
                            color:
                            cur == "$i" ? Colors.transparent : _C.border),
                      ),
                      child: Text("$i",
                          style: TextStyle(
                              color: cur == "$i" ? _C.bg : _C.text,
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5)),
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 14),
        Focus(
          onFocusChange: (v) => c.ratingFocused.value = v,
          child: Obx(() {
            final bool f = c.ratingFocused.value;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                boxShadow: f
                    ? [
                  BoxShadow(
                      color: _C.mint.withOpacity(.18),
                      blurRadius: 14,
                      spreadRadius: 1)
                ]
                    : [],
              ),
              child: TextField(
                controller: RatingValueCont,
                keyboardType: TextInputType.number,
                style: const TextStyle(color: _C.text, fontSize: 15),
                cursorColor: _C.mint,
                decoration: InputDecoration(
                  labelText: "Enter rating value (1-10)",
                  labelStyle: const TextStyle(color: _C.muted, fontSize: 13.5),
                  floatingLabelStyle: const TextStyle(
                      color: _C.mint, fontWeight: FontWeight.w600),
                  filled: true,
                  fillColor: _C.bg.withOpacity(.6),
                  prefixIcon: const Icon(Icons.rate_review_rounded,
                      color: _C.mint, size: 20),
                  contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: _C.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: _C.mint, width: 1.5),
                  ),
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 14),
        Obx(() => _GradientButton(
          label: "Submit rating",
          icon: Icons.send_rounded,
          loading: c.busyKey.value == 'rate',
          onTap: c.busyKey.value.isNotEmpty ? null : _onSubmitRating,
        )),
      ],
    );
  }

  // Approval / task complete
  Widget _buildApprovalSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Obx(() => _StateBanner(
          done: c.userApproval.value == true,
          doneText: "You have approved this booking.",
          pendingText: "You have not approved this booking yet.",
        )),
        const SizedBox(height: 14),
        Obx(() => _GradientButton(
          // No restriction: the button stays active after approving.
          label: c.userApproval.value == true
              ? "Withdraw approval"
              : "Approve booking",
          icon: c.userApproval.value == true
              ? Icons.undo_rounded
              : Icons.check_circle_outline_rounded,
          loading: c.busyKey.value == 'approve',
          onTap: c.busyKey.value.isNotEmpty ? null : _onApproval,
        )),
      ],
    );
  }

  Widget _buildTaskCompleteSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Obx(() => _StateBanner(
          done: c.userTaskComplete.value == true,
          doneText: "You marked this task as completed.",
          pendingText: "Task not marked as completed yet.",
        )),
        const SizedBox(height: 14),
        Obx(() => _GradientButton(
          label: "Change user task complete status",
          icon: Icons.done_all_rounded,
          loading: c.busyKey.value == 'task',
          onTap: c.busyKey.value.isNotEmpty ? null : _onTaskComplete,
        )),
      ],
    );
  }

  // Payment photo examples (assets/images/payment/), normal + full screen
  Widget _buildExamplesSection() {
    const examples = [
      ["Nepal payment example", "assets/images/payment/nepal.jpg"],
      ["PayPal payment example", "assets/images/payment/paypal.jpg"],
    ];

    return LayoutBuilder(builder: (context, box) {
      const double gap = 14;
      final int cols = box.maxWidth >= 440 ? 2 : 1;
      final double tileW =
      math.max(0.0, (box.maxWidth - gap * (cols - 1)) / cols);
      final double hLimit = (MediaQuery.of(context).size.height * 0.4)
          .clamp(200.0, 380.0)
          .toDouble();
      final double side = math.max(0.0, math.min(tileW, hLimit));

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: gap,
            runSpacing: 18,
            alignment: WrapAlignment.center,
            children: [
              for (final e in examples)
                SizedBox(
                  width: side,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(e[0],
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: _C.text,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700)),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: side,
                        height: side,
                        child: _PhotoFrame(
                          onTap: () =>
                              _openFullscreen(e[0], _AssetPhoto(path: e[1])),
                          child: _AssetPhoto(path: e[1]),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Center(
                        child: OutlinedButton.icon(
                          onPressed: () =>
                              _openFullscreen(e[0], _AssetPhoto(path: e[1])),
                          icon: const Icon(Icons.fullscreen_rounded, size: 20),
                          label: const Text("Full screen"),
                          style: _outlinedStyle(),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          const _Hint(
              text:
              "Make sure the amount, date and transaction details are clearly visible in your photo."),
        ],
      );
    });
  }

  // Advance payment: status + picked preview + pick/upload + uploaded photo
  Widget _buildAdvancePaymentUploadSection(BookingInfoModel b) {
    return LayoutBuilder(builder: (context, box) {
      final double hLimit = (MediaQuery.of(context).size.height * 0.4)
          .clamp(200.0, 380.0)
          .toDouble();
      final double side = math.max(0.0, math.min(box.maxWidth, hLimit));

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Status chip
          Obx(() {
            final bool hasPhoto =
                change_photo_cont_getx.imageBytes.value != null;
            return _StateBanner(
              done: hasPhoto,
              doneText: "Photo ready to upload",
              pendingText: "No payment photo selected",
              pendingIcon: Icons.image_not_supported_outlined,
            );
          }),

          // Picked (not yet uploaded) preview
          Obx(() {
            final bytes = change_photo_cont_getx.imageBytes.value;
            return AnimatedSize(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: bytes == null
                  ? const SizedBox(width: double.infinity)
                  : Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _MiniLabel("Selected photo (not uploaded yet)"),
                    const SizedBox(height: 8),
                    Center(
                      child: SizedBox(
                        width: side,
                        height: side,
                        child: _PhotoFrame(
                          onTap: () => _openFullscreen(
                              "Selected photo",
                              _MemoryPhoto(
                                  bytes:
                                  Uint8List.fromList(bytes.toList()))),
                          child: _MemoryPhoto(
                              bytes: Uint8List.fromList(bytes.toList())),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Center(
                      child: OutlinedButton.icon(
                        onPressed: () => _openFullscreen(
                            "Selected photo",
                            _MemoryPhoto(
                                bytes:
                                Uint8List.fromList(bytes.toList()))),
                        icon: const Icon(Icons.fullscreen_rounded,
                            size: 20),
                        label: const Text("Full screen"),
                        style: _outlinedStyle(),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),

          const SizedBox(height: 16),

          // Buttons
          LayoutBuilder(builder: (context, bb) {
            final pick = Obx(() => _GradientButton(
              outlined: true,
              label: "Pick advance payment photo",
              icon: Icons.add_photo_alternate_rounded,
              onTap: c.busyKey.value.isNotEmpty ? null : _onPickPhoto,
            ));
            final upload = Obx(() => _GradientButton(
              label: "Upload advance payment photo",
              icon: Icons.cloud_upload_rounded,
              loading: c.busyKey.value == 'upload',
              onTap: c.busyKey.value.isNotEmpty ? null : _onUploadPhoto,
            ));
            if (bb.maxWidth >= 520) {
              return Row(children: [
                Expanded(child: pick),
                const SizedBox(width: 10),
                Expanded(child: upload),
              ]);
            }
            return Column(children: [pick, const SizedBox(height: 10), upload]);
          }),

          const SizedBox(height: 18),
          Container(height: 1, color: _C.border),
          const SizedBox(height: 16),

          // Uploaded photo (from server)
          Row(
            children: [
              const Expanded(child: _MiniLabel("Uploaded photo")),
              Tooltip(
                message: "Reload photo",
                child: IconButton(
                  onPressed: () => c.reloadPhoto(context),
                  icon: const Icon(Icons.refresh_rounded,
                      color: _C.mint, size: 20),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Obx(() {
            if (b.bookId == null) {
              return _MediaMessage(
                  side: side, text: "No data available. Booking ID is missing.");
            }
            if (c.photoLoading.value) {
              return SizedBox(
                  width: double.infinity,
                  height: side,
                  child: const Center(child: _SkeletonBox()));
            }
            if (c.photoError.value) {
              return _MediaMessage(
                  side: side, text: "Unable to load advance payment photo.");
            }
            final String? url = c.photoUrl.value;
            if (url == null) {
              return _MediaMessage(
                  side: side,
                  text:
                  "No data available. No advance payment photo uploaded yet.");
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: SizedBox(
                    width: side,
                    height: side,
                    child: _PhotoFrame(
                      onTap: () => _openFullscreen(
                          "Advance payment photo", _NetPhoto(url: url)),
                      child: _NetPhoto(url: url),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Center(
                  child: OutlinedButton.icon(
                    onPressed: () => _openFullscreen(
                        "Advance payment photo", _NetPhoto(url: url)),
                    icon: const Icon(Icons.fullscreen_rounded, size: 20),
                    label: const Text("Full screen"),
                    style: _outlinedStyle(),
                  ),
                ),
              ],
            );
          }),
        ],
      );
    });
  }

  // QR preview
  Widget _buildQrPreview(BookingInfoModel b) {
    return LayoutBuilder(builder: (context, box) {
      final double hLimit = (MediaQuery.of(context).size.height * 0.4)
          .clamp(200.0, 380.0)
          .toDouble();
      final double side = math.max(0.0, math.min(box.maxWidth, hLimit));

      if (b.providerNumber == null) {
        return _MediaMessage(
            side: side, text: "No data available. Provider number is missing.");
      }

      return Obx(() {
        if (c.qrLoading.value) {
          return SizedBox(
              width: double.infinity,
              height: side,
              child: const Center(child: _SkeletonBox()));
        }
        if (c.qrError.value) {
          return _MediaMessage(
              side: side, text: "Unable to load advance payment QR.");
        }
        final String? url = c.qrUrl.value;
        if (url == null) {
          return _MediaMessage(
              side: side, text: "No data available. No payment QR uploaded.");
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: SizedBox(
                width: side,
                height: side,
                child: _PhotoFrame(
                  white: true,
                  onTap: () => _openFullscreen("Payment QR",
                      _PhotoFrame(white: true, child: _NetPhoto(url: url))),
                  child: _NetPhoto(url: url),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: OutlinedButton.icon(
                onPressed: () => _openFullscreen("Payment QR",
                    _PhotoFrame(white: true, child: _NetPhoto(url: url))),
                icon: const Icon(Icons.fullscreen_rounded, size: 20),
                label: const Text("Full screen"),
                style: _outlinedStyle(),
              ),
            ),
          ],
        );
      });
    });
  }
}

// Data helpers: null / empty -> null (UI then prints "No data available")
String? _s(Object? v) {
  if (v == null) return null;
  final String t = v.toString().trim();
  if (t.isEmpty || t == "null") return null;
  return t;
}

String? _n(num? n) {
  if (n == null) return null;
  return n % 1 == 0 ? n.toInt().toString() : n.toStringAsFixed(2);
}

// 12-hour format: 05 Mar 2026, 03:09 PM
String? _d(dynamic v) {
  try {
    final String? raw = _s(v);
    if (raw == null) return null;
    final DateTime? d = DateTime.tryParse(raw);
    if (d == null) return raw;
    final DateTime l = d.toLocal();
    const m = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    String two(int x) => x.toString().padLeft(2, '0');
    final int h12 = l.hour % 12 == 0 ? 12 : l.hour % 12;
    final String ap = l.hour >= 12 ? 'PM' : 'AM';
    return '${two(l.day)} ${m[l.month - 1]} ${l.year}, ${two(h12)}:${two(l.minute)} $ap';
  } catch (_) {
    return null;
  }
}

// Confirm dialog / fullscreen
Future<bool> _confirm({
  required String title,
  required String message,
  required String confirmLabel,
  required IconData icon,
}) async {
  try {
    final bool? r = await Get.dialog<bool>(
      AlertDialog(
        backgroundColor: _C.surface,
        scrollable: true,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: _C.border),
        ),
        title: Row(
          children: [
            Icon(icon, color: _C.mint),
            const SizedBox(width: 10),
            Flexible(
              child: Text(title,
                  style: const TextStyle(
                      color: _C.text,
                      fontSize: 18,
                      fontWeight: FontWeight.w700)),
            ),
          ],
        ),
        content:
        Text(message, style: const TextStyle(color: _C.muted, height: 1.5)),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text("Cancel", style: TextStyle(color: _C.muted)),
          ),
          ElevatedButton(
            onPressed: () => Get.back(result: true),
            style: ElevatedButton.styleFrom(
              backgroundColor: _C.accent,
              foregroundColor: Colors.black,
              elevation: 0,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            child: Text(confirmLabel),
          ),
        ],
      ),
      barrierDismissible: false,
    );
    return r == true;
  } catch (_) {
    return false;
  }
}

void _openFullscreen(String label, Widget child) {
  try {
    Get.dialog(
      _FullscreenViewer(label: label, child: child),
      barrierColor: Colors.black87,
      useSafeArea: false,
    );
  } catch (_) {}
}

ButtonStyle _outlinedStyle() => OutlinedButton.styleFrom(
  foregroundColor: _C.text,
  minimumSize: const Size(0, 42),
  side: const BorderSide(color: _C.border, width: 1.2),
  textStyle: const TextStyle(fontWeight: FontWeight.w600),
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
);

// Shared UI pieces
class _Entrance extends StatelessWidget {
  final int index;
  final Widget child;
  const _Entrance({required this.index, required this.child});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 420 + (index * 90).clamp(0, 450)),
      curve: Curves.easeOutCubic,
      builder: (context, v, ch) => Opacity(
        opacity: v,
        child: Transform.translate(offset: Offset(0, (1 - v) * 24), child: ch),
      ),
      child: child,
    );
  }
}

class _SectionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget child;
  const _SectionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
      decoration: BoxDecoration(
        color: _C.surface.withOpacity(.88),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _C.border),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(.28),
              blurRadius: 22,
              offset: const Offset(0, 9)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _C.mint.withOpacity(.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _C.mint.withOpacity(.35)),
                ),
                child: Icon(icon, color: _C.mint, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            color: _C.text,
                            fontSize: 16,
                            fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(subtitle,
                        style:
                        const TextStyle(color: _C.muted, fontSize: 12.5)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;
  const _Chip({required this.icon, required this.text, this.color = _C.mint});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Flexible(
            child: Text(text,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    color: color, fontSize: 11.5, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}

class _MiniLabel extends StatelessWidget {
  final String text;
  const _MiniLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(text,
        style: const TextStyle(
            color: _C.text, fontSize: 13.5, fontWeight: FontWeight.w700));
  }
}

class _Hint extends StatelessWidget {
  final String text;
  const _Hint({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _C.mint.withOpacity(.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _C.mint.withOpacity(.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline_rounded, size: 16, color: _C.mint),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text,
                style: const TextStyle(
                    color: _C.muted, fontSize: 12.5, height: 1.4)),
          ),
        ],
      ),
    );
  }
}

class _StateBanner extends StatelessWidget {
  final bool done;
  final String doneText;
  final String pendingText;
  final IconData pendingIcon;
  const _StateBanner({
    required this.done,
    required this.doneText,
    required this.pendingText,
    this.pendingIcon = Icons.hourglass_empty_rounded,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: _C.bar,
        borderRadius: BorderRadius.circular(12),
        border:
        Border.all(color: done ? _C.mint : _C.border, width: done ? 1.4 : 1),
        boxShadow: done
            ? [
          BoxShadow(
              color: _C.mint.withOpacity(.16),
              blurRadius: 12,
              spreadRadius: 1)
        ]
            : [],
      ),
      child: Row(
        children: [
          Icon(done ? Icons.check_circle_rounded : pendingIcon,
              color: done ? _C.mint : _C.warn, size: 19),
          const SizedBox(width: 10),
          Expanded(
            child: Text(done ? doneText : pendingText,
                style: TextStyle(
                    color: done ? _C.text : _C.muted,
                    fontSize: 13,
                    fontWeight: done ? FontWeight.w600 : FontWeight.w400)),
          ),
        ],
      ),
    );
  }
}

class _GradientButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback? onTap;
  final bool loading;
  final bool outlined;
  const _GradientButton({
    required this.label,
    required this.icon,
    required this.onTap,
    this.loading = false,
    this.outlined = false,
  });

  @override
  Widget build(BuildContext context) {
    final bool disabled = onTap == null && !loading;
    return SizedBox(
      height: 50,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: loading ? null : onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              gradient: outlined
                  ? null
                  : LinearGradient(colors: [
                _C.accent.withOpacity(disabled ? .45 : 1),
                _C.mint.withOpacity(disabled ? .45 : 1),
              ]),
              color: outlined ? _C.surface : null,
              border: outlined ? Border.all(color: _C.border) : null,
              boxShadow: outlined || disabled
                  ? []
                  : [
                BoxShadow(
                    color: _C.accent.withOpacity(.32),
                    blurRadius: 16,
                    offset: const Offset(0, 7)),
              ],
            ),
            child: loading
                ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  valueColor: AlwaysStoppedAnimation<Color>(_C.bg)),
            )
                : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon,
                    size: 18,
                    color: outlined
                        ? _C.mint.withOpacity(disabled ? .5 : 1)
                        : _C.bg),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(label,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      maxLines: 2,
                      style: TextStyle(
                          color: outlined
                              ? _C.text.withOpacity(disabled ? .5 : 1)
                              : _C.bg,
                          fontWeight: FontWeight.w700,
                          fontSize: 14)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Info pieces
class _InfoGroup extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<Widget> children;
  const _InfoGroup(
      {required this.title, required this.icon, required this.children});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: _C.mint),
              const SizedBox(width: 8),
              Expanded(
                child: Text(title.toUpperCase(),
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: _C.mint,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: .8)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          LayoutBuilder(builder: (context, b) {
            final int cols = b.maxWidth >= 520 ? 2 : 1;
            final double w =
            math.max(0.0, (b.maxWidth - (cols - 1) * 10) / cols);
            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final ch in children) SizedBox(width: w, child: ch)
              ],
            );
          }),
        ],
      ),
    );
  }
}

BoxDecoration _tileDeco() => BoxDecoration(
  color: _C.bg.withOpacity(.55),
  borderRadius: BorderRadius.circular(12),
  border: Border.all(color: _C.border),
);

class _LocationTile extends StatelessWidget {
  final String label;
  final num? lat;
  final num? lon;

  const _LocationTile({
    required this.label,
    required this.lat,
    required this.lon,
  });

  bool get _hasCoords => lat != null && lon != null;

  @override
  Widget build(BuildContext context) {
    final Widget content = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: _tileDeco(),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.my_location_rounded, size: 16, color: _C.mint),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(color: _C.muted, fontSize: 11.5)),
                const SizedBox(height: 2),
                Text(
                  _hasCoords ? "$lat, $lon" : "No data available",
                  style: TextStyle(
                    color: _hasCoords ? _C.text : _C.muted,
                    fontSize: 13.5,
                    height: 1.35,
                    fontWeight:
                    _hasCoords ? FontWeight.w600 : FontWeight.w400,
                    fontStyle:
                    _hasCoords ? FontStyle.normal : FontStyle.italic,
                  ),
                ),
              ],
            ),
          ),
          if (_hasCoords) ...[
            const SizedBox(width: 8),
            const Icon(Icons.open_in_new_rounded, size: 15, color: _C.mint),
          ],
        ],
      ),
    );

    if (!_hasCoords) return content;

    return Tooltip(
      message: "Copy and open in Google Maps",
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _copyAndOpenMap(lat!, lon!),
          child: content,
        ),
      ),
    );
  }
}

Future<void> _copyAndOpenMap(num lat, num lon) async {
  // Open the map first, while the tap is still active, so browser pop-up
  // blockers don't stop the new tab.
  try {
    final Uri uri = Uri.parse(
        "https://www.google.com/maps/search/?api=1&query=$lat,$lon");
    launchUrl(uri, mode: LaunchMode.externalApplication).then((ok) {
      if (!ok) Toast.Toastmsg("Unable to open Google Maps.");
    }).catchError((_) {
      Toast.Toastmsg("Unable to open Google Maps.");
    });
  } catch (_) {
    Toast.Toastmsg("Unable to open Google Maps.");
  }

  try {
    await Clipboard.setData(ClipboardData(text: "$lat, $lon"));
    Toast.Toastmsg("Coordinates copied.");
  } catch (_) {}
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? value;
  const _InfoTile(this.icon, this.label, this.value);

  @override
  Widget build(BuildContext context) {
    final bool empty = value == null;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: _tileDeco(),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: _C.mint),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(color: _C.muted, fontSize: 11.5)),
                const SizedBox(height: 2),
                Text(empty ? "No data available" : value!,
                    softWrap: true,
                    style: TextStyle(
                        color: empty ? _C.muted : _C.text,
                        fontSize: 13.5,
                        height: 1.35,
                        fontStyle: empty ? FontStyle.italic : FontStyle.normal,
                        fontWeight: empty ? FontWeight.w400 : FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusTile extends StatelessWidget {
  final String label;
  final bool? value;
  const _StatusTile(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    final bool known = value != null;
    final bool yes = value == true;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: _tileDeco(),
      child: Row(
        children: [
          Expanded(
            child: Text(label,
                style: const TextStyle(color: _C.muted, fontSize: 12.5
                )
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: _Chip(
              icon: !known
                  ? Icons.help_outline_rounded
                  : (yes ? Icons.check_circle_rounded : Icons.cancel_rounded),
              text: !known ? "No data available" : (yes ? "Yes" : "No"),
              color: !known ? _C.muted : (yes ? _C.mint : _C.warn),
            ),
          ),
        ],
      ),
    );
  }
}

class _RatingTile extends StatelessWidget {
  final String label;
  final num? value;
  const _RatingTile({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final num? v = value;
    final bool none = v == null;
    final bool unrated = v != null && v <= 0;
    final double frac = (v == null ? 0.0 : (v / 10).clamp(0.0, 1.0)).toDouble();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: _tileDeco(),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.star_rounded, size: 20, color: _C.warn),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(color: _C.muted, fontSize: 11.5)),
                const SizedBox(height: 3),
                Text(
                  none
                      ? "No data available"
                      : (unrated ? "Not rated yet" : "${_n(v)} / 10"),
                  style: TextStyle(
                      color: none || unrated ? _C.muted : _C.text,
                      fontSize: none || unrated ? 13.5 : 17,
                      fontStyle: none ? FontStyle.italic : FontStyle.normal,
                      fontWeight: FontWeight.w800),
                ),
                if (!none && !unrated) ...[
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: frac),
                      duration: const Duration(milliseconds: 500),
                      curve: Curves.easeOutCubic,
                      builder: (context, t, _) => LinearProgressIndicator(
                        value: t,
                        minHeight: 7,
                        backgroundColor: _C.border,
                        valueColor: const AlwaysStoppedAnimation<Color>(_C.warn),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Photo pieces
class _PhotoFrame extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final bool white;
  const _PhotoFrame({required this.child, this.onTap, this.white = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(white ? 10 : 8),
      decoration: BoxDecoration(
        color: white ? Colors.white : _C.frame,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _C.border),
        boxShadow: [
          BoxShadow(
              color: _C.accent.withOpacity(.14),
              blurRadius: 22,
              spreadRadius: 1),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          child,
          if (onTap != null) ...[
            Positioned.fill(
              child: Material(
                color: Colors.transparent,
                child: InkWell(onTap: onTap),
              ),
            ),
            Positioned(
              right: 4,
              bottom: 4,
              child: IgnorePointer(
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: _C.bar.withOpacity(.85),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: _C.border),
                  ),
                  child: const Icon(Icons.zoom_out_map_rounded,
                      color: _C.mint, size: 16),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _BrokenIcon extends StatelessWidget {
  const _BrokenIcon();

  @override
  Widget build(BuildContext context) => const Center(
    child: Icon(Icons.broken_image_outlined, color: _C.muted, size: 36),
  );
}

class _NetPhoto extends StatelessWidget {
  final String url;
  const _NetPhoto({required this.url});

  @override
  Widget build(BuildContext context) {
    return Image.network(
      url,
      fit: BoxFit.contain,
      loadingBuilder: (context, child, p) => p == null
          ? child
          : const Center(
        child: SizedBox(
          width: 28,
          height: 28,
          child: CircularProgressIndicator(
              strokeWidth: 2.5, color: _C.accent),
        ),
      ),
      errorBuilder: (context, e, st) => const _BrokenIcon(),
    );
  }
}

class _AssetPhoto extends StatelessWidget {
  final String path;
  const _AssetPhoto({required this.path});

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      path,
      fit: BoxFit.contain,
      errorBuilder: (context, e, st) => const Center(
        child: Padding(
          padding: EdgeInsets.all(8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.image_not_supported_rounded,
                  color: _C.muted, size: 34),
              SizedBox(height: 8),
              Text("Example not available",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: _C.muted, fontSize: 12.5)),
            ],
          ),
        ),
      ),
    );
  }
}

class _MemoryPhoto extends StatelessWidget {
  final Uint8List bytes;
  const _MemoryPhoto({required this.bytes});

  @override
  Widget build(BuildContext context) {
    return Image.memory(
      bytes,
      fit: BoxFit.contain,
      gaplessPlayback: true,
      errorBuilder: (context, e, st) => const _BrokenIcon(),
    );
  }
}

class _MediaMessage extends StatelessWidget {
  final double side;
  final String text;
  const _MediaMessage({required this.side, required this.text});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        width: side,
        height: math.min(side, 220.0),
        child: Container(
          decoration: BoxDecoration(
            color: _C.frame,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _C.border),
          ),
          child: Center(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.image_outlined, color: _C.muted, size: 36),
                    const SizedBox(height: 10),
                    Text(text,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: _C.muted, fontSize: 13, height: 1.4)),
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

class _EmptyState extends StatelessWidget {
  final String text;
  const _EmptyState({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 44, horizontal: 20),
      decoration: BoxDecoration(
        color: _C.surface.withOpacity(.88),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _C.border),
      ),
      child: Column(
        children: [
          const Icon(Icons.inbox_rounded, color: _C.muted, size: 46),
          const SizedBox(height: 12),
          Text(text,
              textAlign: TextAlign.center,
              style: const TextStyle(color: _C.muted, fontSize: 14)),
        ],
      ),
    );
  }
}

class _SkeletonBox extends StatefulWidget {
  const _SkeletonBox();

  @override
  State<_SkeletonBox> createState() => _SkeletonBoxState();
}

class _SkeletonBoxState extends State<_SkeletonBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ac = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1100))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _ac.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: .4, end: 1)
          .animate(CurvedAnimation(parent: _ac, curve: Curves.easeInOut)),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(.07),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _C.border),
        ),
      ),
    );
  }
}

// Fullscreen viewer
class _FullscreenViewer extends StatelessWidget {
  final String label;
  final Widget child;
  const _FullscreenViewer({required this.label, required this.child});

  @override
  Widget build(BuildContext context) {
    return SizedBox.expand(
      child: Material(
        color: _C.bg,
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: _C.text,
                              fontSize: 16,
                              fontWeight: FontWeight.w700)),
                    ),
                    const SizedBox(width: 10),
                    Tooltip(
                      message: "Close",
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => Get.back(),
                        child: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: _C.text, width: 1.2),
                          ),
                          child: const Icon(Icons.close_rounded, color: _C.text),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
                  child: InteractiveViewer(
                    minScale: .8,
                    maxScale: 5,
                    child: Center(child: child),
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

// Ambient background: blurred emerald/mint blobs + glass bubbles (never blocks taps)
class _AmbientBackground extends StatelessWidget {
  const _AmbientBackground();

  Widget _blob({
    double? left,
    double? right,
    double? top,
    double? bottom,
    required double size,
    required Color color,
    required double opacity,
  }) {
    return Positioned(
      left: left,
      right: right,
      top: top,
      bottom: bottom,
      child: ImageFiltered(
        imageFilter:
        ImageFilter.blur(sigmaX: 45, sigmaY: 45, tileMode: TileMode.decal),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [color.withOpacity(opacity), color.withOpacity(0)],
            ),
          ),
        ),
      ),
    );
  }

  Widget _bubble({
    double? left,
    double? right,
    double? top,
    double? bottom,
    required double size,
  }) {
    return Positioned(
      left: left,
      right: right,
      top: top,
      bottom: bottom,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white.withOpacity(.07),
              Colors.white.withOpacity(.01)
            ],
          ),
          border: Border.all(color: Colors.white.withOpacity(.07)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: LayoutBuilder(builder: (context, box) {
        final double w = box.hasBoundedWidth ? box.maxWidth : 800;
        final double h = box.hasBoundedHeight ? box.maxHeight : 800;
        final double base = math.max(w, h);
        final double small = math.min(w, h);

        return Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            _blob(left: -w * .18, top: -h * .12, size: base * .70, color: _C.accent, opacity: .16),
            _blob(right: -w * .22, top: h * .28, size: base * .60, color: _C.mint, opacity: .12),
            _blob(left: w * .08, bottom: -h * .22, size: base * .75, color: _C.accent, opacity: .12),
            _bubble(right: w * .10, top: h * .06, size: (small * .16).clamp(40.0, 150.0).toDouble()),
            _bubble(left: w * .06, top: h * .42, size: (small * .10).clamp(28.0, 100.0).toDouble()),
            _bubble(right: w * .18, bottom: h * .10, size: (small * .20).clamp(50.0, 190.0).toDouble()),
            _bubble(left: w * .40, bottom: h * .04, size: (small * .07).clamp(20.0, 70.0).toDouble()),
          ],
        );
      }),
    );
  }
}