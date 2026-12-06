import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:app/constant/Server_Database.dart';
import 'package:app/models/AdvertisementInfoModel.dart';

import 'package:app/state%20management/getx/home/home_scrn_getx.dart';
import 'package:app/web/authentication/Login.dart';
import 'package:app/web/common%20method/Commmon_Method.dart';
import 'package:app/web/common%20method/date_time.dart';
import 'package:app/web/common%20method/unread_message_getx.dart';
import 'package:app/web/common%20widget/design/bolbs_background.dart';
import 'package:app/web/common%20widget/message_app_bar_icon.dart';

import 'package:app/web/communication/chat/chat_screen.dart';
import 'package:app/web/footer/Footer.dart';
import 'package:app/web/header/Header.dart';

import '../../constant/variable.dart';
import '../../state management/getx/home/notification_bell_getx.dart';
import 'notification_bell.dart';

// =============================================================================
// PALETTE
// =============================================================================
class _C {
  static const Color bg = Color(0xFF0F1F17);
  static const Color surface = Color(0xFF162E22);
  static const Color border = Color(0xFF234232);
  static const Color text = Color(0xFFE6F4EA);
  static const Color muted = Color(0xFF9AA8A0);
  static const Color accent = Color(0xFF22C55E);
  static const Color mint = Color(0xFF34D399);
}

const String _noData = 'Data not available';

String _orNoData(String? v) {
  final String t = (v ?? '').trim();
  return (t.isEmpty || t.toLowerCase() == 'null') ? _noData : t;
}

String? _clean(String? v) {
  final String t = (v ?? '').trim();
  return (t.isEmpty || t.toLowerCase() == 'null') ? null : t;
}

/// Turns a server path such as "/uploads/ad.jpg" into a full URL.
/// Values that already start with http or https are returned unchanged.
String? _resolveUrl(String? raw) {
  final String? p = _clean(raw);
  if (p == null) return null;
  if (p.startsWith('http://') || p.startsWith('https://')) return p;
  final String base = Backend_Server_Url.endsWith('/')
      ? Backend_Server_Url
      : '$Backend_Server_Url/';
  return base + p.replaceFirst(RegExp(r'^/+'), '');
}

/// Real-world link (urlLink). It is never joined with the backend URL.
/// Adds https:// only when the link has no scheme.
String? _linkUrl(String? raw) {
  final String? p = _clean(raw);
  if (p == null) return null;
  final bool hasScheme = RegExp(r'^[a-zA-Z][a-zA-Z0-9+.\-]*:').hasMatch(p);
  if (hasScheme) return p;
  return 'https://${p.replaceFirst(RegExp(r'^/+'), '')}';
}

class _MediaItem {
  final String url;
  final bool isVideo;
  const _MediaItem({required this.url, required this.isVideo});
}

List<_MediaItem> _mediaItems(AdvertisementInfoModel ad) {
  final String? photo = _resolveUrl(ad.photo);
  final String? video = _resolveUrl(ad.video);
  return [
    if (photo != null) _MediaItem(url: photo, isVideo: false),
    if (video != null) _MediaItem(url: video, isVideo: true),
  ];
}

// =============================================================================
// SCREEN
// =============================================================================
class HomeScreenUi extends StatefulWidget {
  final bool UserLogin;
  final String User_JwtToken;
  final String User_Email;

  const HomeScreenUi({
    super.key,
    required this.UserLogin,
    required this.User_JwtToken,
    required this.User_Email,
  });

  @override
  State<HomeScreenUi> createState() => _HomeScreenUiState();
}

class _HomeScreenUiState extends State<HomeScreenUi> {
  final String _tag = UniqueKey().toString();
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  late final HomeScrnGetx c;
  late final NotificationCenterGetx n;

  @override
  void initState() {
    super.initState();
    c = Get.put(HomeScrnGetx(), tag: _tag);
    c.init(
      context: context,
      userLogin: widget.UserLogin,
      jwt: widget.User_JwtToken,
    );

    n = Get.put(NotificationCenterGetx(), tag: _tag)
      ..init(email: widget.User_Email, jwtToken: widget.User_JwtToken);

    if (widget.UserLogin) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) n.loadAll(context);
      });
    }
  }

  @override
  void dispose() {
    // Delete after the tree has finished disposing, so the PageView and
    // TextField are detached before their controllers are disposed.
    Future.microtask(() {
      Get.delete<HomeScrnGetx>(tag: _tag);
      Get.delete<NotificationCenterGetx>(tag: _tag);
    });
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // ACTIONS
  // ---------------------------------------------------------------------------
  Future<void> _refreshAll({bool showToast = false}) async {
    await c.refreshAll(context, n);
    if (!mounted || !showToast) return;
    Toast.Toastmsg(c.refreshFailed.value
        ? 'Could not refresh. Please try again.'
        : 'Updated.');
  }

  void _openNotifications() {
    try {
      _scaffoldKey.currentState?.openEndDrawer();
      n.openNotifications(context);
    } catch (e) {
      debugPrint('[Home] bell error: $e');
    }
  }

  void _closeNotifications() {
    try {
      _scaffoldKey.currentState?.closeEndDrawer();
    } catch (e) {
      debugPrint('[Home] close drawer error: $e');
    }
  }

  Future<void> _openChat() async {
    try {
      final int? number = await c.readUserNumber();
      if (!mounted) return;
      if (number == null) {
        Toast.Toastmsg('Your user number is not available.');
        return;
      }
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatScreen(
            User_JwtToken: widget.User_JwtToken,
            CurrentUserNumber: number,
          ),
        ),
      );
      // Show new messages and status changes made in chat.
      if (mounted) _refreshAll();
    } catch (e) {
      debugPrint('[Home] open chat error: $e');
    }
  }

  void _goLogin() {
    try {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => LoginScreen(User_JwtToken: widget.User_JwtToken),
        ),
      );
    } catch (e) {
      debugPrint('[Home] login navigation error: $e');
    }
  }

  /// Opens a link in the browser.
  Future<void> _openLink(String? raw) async {
    try {
      final String? url = _linkUrl(raw);
      if (url == null) {
        Toast.Toastmsg('Link is not available.');
        return;
      }
      final Uri? uri = Uri.tryParse(url);
      if (uri == null) {
        Toast.Toastmsg('Link is not valid.');
        return;
      }
      final bool opened =
      await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened) Toast.Toastmsg('Could not open the link.');
    } catch (e) {
      debugPrint('[Home] open link error: $e');
      Toast.Toastmsg('Could not open the link.');
    }
  }

  /// Opens the fullscreen viewer on the media currently showing.
  void _openFullscreen(AdvertisementInfoModel ad) {
    try {
      final List<_MediaItem> items = _mediaItems(ad);
      if (items.isEmpty) {
        Toast.Toastmsg('Media is not available.');
        return;
      }
      int start = items.indexWhere((m) => m.isVideo == c.showVideo.value);
      if (start < 0) start = 0;
      Navigator.push(
        context,
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (_) => _FullMediaPage(
            items: items,
            initialIndex: start,
            title: _orNoData(_clean(ad.tittle)),
          ),
        ),
      );
    } catch (e) {
      debugPrint('[Home] fullscreen error: $e');
    }
  }

  // ---------------------------------------------------------------------------
  // BUILD
  // ---------------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: _C.bg,
      endDrawer: widget.UserLogin
          ? NotificationsDrawerPanel(c: n, onClose: _closeNotifications)
          : null,
      body: Stack(
        children: [
          const Positioned.fill(
              child: IgnorePointer(child: AmbientBackground())),
          SafeArea(
            child: widget.UserLogin ? _memberView() : _guestView(),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // GUEST VIEW: login request only
  // ---------------------------------------------------------------------------
  Widget _guestView() {
    return LayoutBuilder(
      builder: (context, box) {
        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: _Entrance(
                    index: 0,
                    child: _Glass(
                      padding: const EdgeInsets.fromLTRB(26, 32, 26, 28),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Center(
                            child: _FloatingIcon(
                              icon: Icons.lock_outline_rounded,
                              size: 84,
                            ),
                          ),
                          const SizedBox(height: 24),
                          const Text(
                            'Please log in to continue',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: _C.text,
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -.3,
                            ),
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            'Log in to see advertisements, messages and all available services.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: _C.muted,
                              fontSize: 14,
                              height: 1.55,
                            ),
                          ),
                          const SizedBox(height: 28),
                          SizedBox(
                            height: 52,
                            child: FilledButton.icon(
                              onPressed: _goLogin,
                              style: FilledButton.styleFrom(
                                backgroundColor: _C.accent,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              icon: const Icon(Icons.login_rounded, size: 20),
                              label: const Text(
                                'Login',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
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

  // ---------------------------------------------------------------------------
  // MEMBER VIEW
  // ---------------------------------------------------------------------------
  Widget _memberView() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        children: [
          Header(
            UserLogin: widget.UserLogin,
            User_JwtToken: widget.User_JwtToken,
            User_Email: widget.User_Email,
          ),
          LayoutBuilder(
            builder: (context, box) {
              final double w = box.maxWidth;
              final double hPad = w < 600 ? 16 : (w < 1000 ? 28 : 48);
              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1200),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(hPad, 20, hPad, 36),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _Entrance(index: 0, child: _topBar()),
                        const SizedBox(height: 16),
                        _Entrance(index: 1, child: _adsSection()),
                        const SizedBox(height: 24),
                        _Entrance(index: 2, child: _hero()),
                        const SizedBox(height: 16),
                        _Entrance(index: 3, child: _communicateCard()),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
          Footer(User_JwtToken: widget.User_JwtToken),
        ],
      ),
    );
  }

  /// Message icon, notification bell and refresh button, all shared widgets.
  Widget _topBar() {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Welcome back',
                style: TextStyle(color: _C.muted, fontSize: 12.5),
              ),
              Obx(() {
                final DateTime? t = c.lastUpdated.value;
                if (c.refreshFailed.value) {
                  return const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Text(
                      'Could not refresh',
                      style: TextStyle(
                          color: Color(0xFFF87171), fontSize: 11),
                    ),
                  );
                }
                if (t == null) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    'Updated ${_timeText(t)}',
                    style: const TextStyle(color: _C.mint, fontSize: 11),
                  ),
                );
              }),
              SizedBox(height: 3),
              Text(
                'Featured',
                style: TextStyle(
                  color: _C.text,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -.3,
                ),
              ),
            ],
          ),
        ),
        MessageAppBarIcon(
          jwt: widget.User_JwtToken,
          onOpen: _openChat,
        ),
        const SizedBox(width: 10),
        Obx(() => NotificationBell(
          hasNew: n.hasNew,
          count: n.newCount,
          onTap: _openNotifications,
        )),
        const SizedBox(width: 10),
        Obx(() => _RefreshButton(
          loading: c.isRefreshing.value,
          onTap: () => _refreshAll(showToast: true),
        )),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // ADVERTISEMENTS: search, carousel, controls, details
  // ---------------------------------------------------------------------------
  Widget _adsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _searchBar(),
        const SizedBox(height: 14),
        Obx(() {
          final List<AdvertisementInfoModel> list = c.filteredAds;

          if (c.isLoadingAds.value && c.advertisements.isEmpty) {
            return _adsSkeleton();
          }
          if (c.advertisements.isEmpty) {
            return _noDataCard(icon: Icons.campaign_outlined, text: _noData);
          }
          if (list.isEmpty) {
            return _noDataCard(
              icon: Icons.search_off_rounded,
              text: 'No advertisement matches your search.',
            );
          }
          return _carousel(list);
        }),
      ],
    );
  }

  Widget _searchBar() {
    return _Glass(
      radius: 18,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Row(
        children: [
          const Icon(Icons.search_rounded, color: _C.mint, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: c.searchCtrl,
              onChanged: c.setQuery,
              cursorColor: _C.accent,
              style: const TextStyle(color: _C.text, fontSize: 14),
              decoration: const InputDecoration(
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.symmetric(vertical: 15),
                hintText: 'Search by advertisement ID or title',
                hintStyle: TextStyle(color: _C.muted, fontSize: 14),
              ),
            ),
          ),
          Obx(() => c.searchQuery.value.isEmpty
              ? const SizedBox.shrink()
              : IconButton(
            tooltip: 'Clear',
            icon: const Icon(Icons.close_rounded, color: _C.muted),
            onPressed: c.clearSearch,
          )),
        ],
      ),
    );
  }

  Widget _carousel(List<AdvertisementInfoModel> list) {
    return LayoutBuilder(
      builder: (context, box) {
        final double w = box.maxWidth;
        final double h = w < 600 ? 240 : (w < 1000 ? 310 : 380);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Glass(
              radius: 26,
              padding: const EdgeInsets.all(8),
              child: SizedBox(
                height: h,
                child: PageView.builder(
                  controller: c.pageController,
                  itemCount: list.length,
                  onPageChanged: c.onAdPageChanged,
                  itemBuilder: (_, i) => _MediaPage(
                    c: c,
                    ad: list[i],
                    index: i,
                    onFullscreen: () => _openFullscreen(list[i]),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            _controls(list.length),
            const SizedBox(height: 16),
            Obx(() {
              final int i = c.adIndex.value.clamp(0, list.length - 1).toInt();
              final AdvertisementInfoModel ad = list[i];
              return AnimatedSwitcher(
                duration: const Duration(milliseconds: 350),
                switchInCurve: Curves.easeOutCubic,
                child: KeyedSubtree(
                  key: ValueKey('ad_${HomeScrnGetx.idText(ad)}_$i'),
                  child: _detailsCard(ad),
                ),
              );
            }),
          ],
        );
      },
    );
  }

  Widget _controls(int count) {
    return Row(
      children: [
        _NavButton(
          icon: Icons.chevron_left_rounded,
          label: 'Previous',
          leading: true,
          onTap: c.previous,
        ),
        Expanded(
          child: Center(
            child: Obx(() {
              final int i = c.adIndex.value.clamp(0, count - 1).toInt();
              return Text(
                '${i + 1} / $count',
                style: const TextStyle(
                  color: _C.text,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              );
            }),
          ),
        ),
        _NavButton(
          icon: Icons.chevron_right_rounded,
          label: 'Next',
          leading: false,
          onTap: c.next,
        ),
      ],
    );
  }

  Widget _detailsCard(AdvertisementInfoModel ad) {
    final String id = HomeScrnGetx.idText(ad);
    final String? title = _clean(ad.tittle);
    final String? rawDate = _clean(ad.uploadedAt);
    final String? date =
    rawDate == null ? null : _clean(formatDateTime(rawDate));
    final String? link = _linkUrl(ad.urlLink);

    return _Glass(
      radius: 24,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.info_outline_rounded, color: _C.mint, size: 20),
              SizedBox(width: 8),
              Text(
                'Advertisement details',
                style: TextStyle(
                  color: _C.text,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _DetailRow(
            icon: Icons.tag_rounded,
            label: 'Advertisement ID',
            value: _orNoData(id.isEmpty ? null : id),
          ),
          _DetailRow(
            icon: Icons.title_rounded,
            label: 'Title',
            value: _orNoData(title),
          ),
          _DetailRow(
            icon: Icons.schedule_rounded,
            label: 'Uploaded at',
            value: _orNoData(date),
          ),
          _DetailRow(
            icon: Icons.link_rounded,
            label: 'Link',
            value: _orNoData(link),
            isLink: link != null,
            onTap: link == null ? null : () => _openLink(link),
          ),
        ],
      ),
    );
  }

  Widget _adsSkeleton() {
    return const _Glass(
      child: SizedBox(
        height: 240,
        child: Center(
          child: CircularProgressIndicator(strokeWidth: 2, color: _C.accent),
        ),
      ),
    );
  }

  Widget _noDataCard({required IconData icon, required String text}) {
    return _Glass(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: _C.muted, size: 22),
          const SizedBox(width: 10),
          Text(
            text,
            style: const TextStyle(
              color: _C.muted,
              fontSize: 14,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // HERO
  // ---------------------------------------------------------------------------
  Widget _hero() {
    return LayoutBuilder(
      builder: (context, box) {
        final bool wide = box.maxWidth >= 760;

        final Widget text = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _pill('A better way to get things done'),
            const SizedBox(height: 18),
            Text(
              'Everything you need,\nin one simple place.',
              style: TextStyle(
                color: _C.text,
                fontSize: wide ? 42 : 30,
                height: 1.08,
                fontWeight: FontWeight.w800,
                letterSpacing: -1.2,
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Explore our services, connect with the right people, '
                  'and make your everyday experience simpler.',
              style: TextStyle(color: _C.muted, fontSize: 15, height: 1.6),
            ),
            const SizedBox(height: 22),
            const Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _StatChip(icon: Icons.flash_on_rounded, text: 'Simple'),
                _StatChip(icon: Icons.security_rounded, text: 'Secure'),
                _StatChip(icon: Icons.devices_rounded, text: 'Responsive'),
              ],
            ),
          ],
        );

        return _Glass(
          padding: EdgeInsets.all(wide ? 36 : 22),
          child: wide
              ? Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(flex: 7, child: text),
              const SizedBox(width: 32),
              Expanded(
                flex: 4,
                child: Center(child: _heroVisual(size: 200)),
              ),
            ],
          )
              : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              text,
              const SizedBox(height: 24),
              Center(child: _heroVisual(size: 150)),
            ],
          ),
        );
      },
    );
  }

  Widget _heroVisual({required double size}) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  _C.accent.withOpacity(.28),
                  _C.accent.withOpacity(.04),
                  Colors.transparent,
                ],
              ),
            ),
          ),
          _FloatingIcon(
            icon: Icons.dashboard_customize_rounded,
            size: size * .58,
          ),
          Positioned(
            top: size * .04,
            right: size * .04,
            child: _FloatingIcon(
              icon: Icons.check_circle_rounded,
              size: size * .2,
            ),
          ),
          Positioned(
            bottom: size * .06,
            left: size * .02,
            child: _FloatingIcon(
              icon: Icons.star_rounded,
              size: size * .2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _pill(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: _C.accent.withOpacity(.10),
        borderRadius: BorderRadius.circular(50),
        border: Border.all(color: _C.accent.withOpacity(.22)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.auto_awesome_rounded, color: _C.mint, size: 15),
          const SizedBox(width: 7),
          Text(
            text,
            style: const TextStyle(
              color: _C.mint,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // COMMUNICATE ACTION
  // ---------------------------------------------------------------------------
  Widget _communicateCard() {
    return _Glass(
      padding: EdgeInsets.zero,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: _openChat,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: _C.accent.withOpacity(.12),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _C.accent.withOpacity(.35)),
                  ),
                  child: const Icon(Icons.chat_bubble_rounded,
                      color: _C.accent, size: 22),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Communicate with people',
                        style: TextStyle(
                          color: _C.text,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'Open your conversations and messages',
                        style: TextStyle(color: _C.muted, fontSize: 12.5),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded,
                    color: _C.mint, size: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// MEDIA PAGE (one per advertisement in the carousel)
// =============================================================================
class _MediaPage extends StatelessWidget {
  final HomeScrnGetx c;
  final AdvertisementInfoModel ad;
  final int index;
  final VoidCallback onFullscreen;

  const _MediaPage({
    required this.c,
    required this.ad,
    required this.index,
    required this.onFullscreen,
  });

  @override
  Widget build(BuildContext context) {
    final String? photo = _resolveUrl(ad.photo);
    final String? video = _resolveUrl(ad.video);
    final bool both = photo != null && video != null;

    return Obx(() {
      final bool current = c.adIndex.value == index;
      // Video plays only on the visible page, and only when chosen or when
      // there is no photo.
      final bool playVideo =
          video != null && ((c.showVideo.value && current) || photo == null);

      final Widget media = playVideo
          ? _VideoView(
        key: ValueKey('video_$video'),
        url: video,
        autoPlay: false,
        showControls: true,
      )
          : (photo == null
          ? _mediaPlaceholder()
          : GestureDetector(
        onTap: onFullscreen,
        child: _PhotoView(url: photo),
      ));

      return ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          fit: StackFit.expand,
          children: [
            media,
            if (both)
              Positioned(
                top: 12,
                left: 12,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(.45),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _C.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _ModeChip(
                        label: 'Photo',
                        icon: Icons.image_rounded,
                        selected: !c.showVideo.value,
                        onTap: () => c.showVideo.value = false,
                      ),
                      _ModeChip(
                        label: 'Video',
                        icon: Icons.play_circle_rounded,
                        selected: c.showVideo.value,
                        onTap: () => c.showVideo.value = true,
                      ),
                    ],
                  ),
                ),
              ),
            Positioned(
              top: 12,
              right: 12,
              child: _CircleButton(
                icon: Icons.fullscreen_rounded,
                tooltip: 'Full screen',
                onTap: onFullscreen,
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _mediaPlaceholder() {
    return Container(
      color: _C.surface,
      alignment: Alignment.center,
      child: const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.image_not_supported_outlined, color: _C.muted, size: 32),
          SizedBox(height: 8),
          Text(
            _noData,
            style: TextStyle(color: _C.muted, fontStyle: FontStyle.italic),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// PHOTO VIEW
// =============================================================================
class _PhotoView extends StatelessWidget {
  final String url;
  final bool fit;
  const _PhotoView({required this.url, this.fit = true});

  @override
  Widget build(BuildContext context) {
    return Image.network(
      url,
      fit: fit ? BoxFit.cover : BoxFit.contain,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return const Center(
          child: CircularProgressIndicator(strokeWidth: 2, color: _C.accent),
        );
      },
      errorBuilder: (_, __, ___) => Container(
        color: _C.surface,
        alignment: Alignment.center,
        child: const Text(
          _noData,
          style: TextStyle(color: _C.muted, fontStyle: FontStyle.italic),
        ),
      ),
    );
  }
}

// =============================================================================
// VIDEO VIEW (media_kit, same package as the shared media screen)
// =============================================================================
class _VideoView extends StatefulWidget {
  final String url;
  final bool autoPlay;
  final bool showControls;
  const _VideoView({
    super.key,
    required this.url,
    this.autoPlay = false,
    this.showControls = true,
  });

  @override
  State<_VideoView> createState() => _VideoViewState();
}

class _VideoViewState extends State<_VideoView> {
  late final Player _player = Player();
  late final VideoController _vc = VideoController(_player);
  final ValueNotifier<String?> _error = ValueNotifier<String?>(null);
  final List<StreamSubscription> _subs = [];

  @override
  void initState() {
    super.initState();
    try {
      _subs.add(_player.stream.error.listen((e) {
        debugPrint('[Home] video error: $e');
        _error.value = 'Video could not be loaded.';
      }));
      _player.open(Media(widget.url), play: widget.autoPlay);
    } catch (e) {
      debugPrint('[Home] video open error: $e');
      _error.value = 'Video could not be loaded.';
    }
  }

  @override
  void dispose() {
    for (final StreamSubscription s in _subs) {
      s.cancel();
    }
    _error.dispose();
    _player.dispose();
    super.dispose();
  }

  void _toggle() {
    try {
      _player.playOrPause();
    } catch (e) {
      debugPrint('[Home] video toggle error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _toggle,
      child: Container(
        color: Colors.black,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Video(
              controller: _vc,
              controls: NoVideoControls,
              fit: BoxFit.contain,
            ),

            // Error message
            ValueListenableBuilder<String?>(
              valueListenable: _error,
              builder: (_, err, __) => err == null
                  ? const SizedBox.shrink()
                  : Center(
                child: Text(
                  err,
                  style: const TextStyle(
                    color: _C.muted,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
            ),

            // Play icon, shown while paused
            StreamBuilder<bool>(
              stream: _player.stream.playing,
              initialData: _player.state.playing,
              builder: (_, snap) {
                final bool playing = snap.data ?? false;
                return AnimatedOpacity(
                  duration: const Duration(milliseconds: 200),
                  opacity: playing ? 0 : 1,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(.5),
                        shape: BoxShape.circle,
                        border: Border.all(color: _C.mint.withOpacity(.6)),
                      ),
                      child: const Icon(Icons.play_arrow_rounded,
                          color: _C.mint, size: 36),
                    ),
                  ),
                );
              },
            ),

            // Progress bar
            if (widget.showControls)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: _ProgressBar(player: _player),
              ),
          ],
        ),
      ),
    );
  }
}

class _ProgressBar extends StatelessWidget {
  final Player player;
  const _ProgressBar({required this.player});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Duration>(
      stream: player.stream.position,
      initialData: player.state.position,
      builder: (_, posSnap) {
        return StreamBuilder<Duration>(
          stream: player.stream.duration,
          initialData: player.state.duration,
          builder: (_, durSnap) {
            final double maxMs = (durSnap.data?.inMilliseconds ?? 0) <= 0
                ? 1
                : durSnap.data!.inMilliseconds.toDouble();
            final double curMs = (posSnap.data?.inMilliseconds ?? 0)
                .toDouble()
                .clamp(0, maxMs)
                .toDouble();
            return SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 3,
                thumbShape:
                const RoundSliderThumbShape(enabledThumbRadius: 5),
                overlayShape:
                const RoundSliderOverlayShape(overlayRadius: 10),
                activeTrackColor: _C.accent,
                inactiveTrackColor: Colors.white.withOpacity(.25),
                thumbColor: _C.accent,
              ),
              child: Slider(
                min: 0,
                max: maxMs,
                value: curMs,
                onChanged: (v) {
                  try {
                    player.seek(Duration(milliseconds: v.round()));
                  } catch (_) {}
                },
              ),
            );
          },
        );
      },
    );
  }
}

// =============================================================================
// FULLSCREEN VIEWER (swipe between this advertisement's photo and video)
// =============================================================================
class _FullMediaPage extends StatefulWidget {
  final List<_MediaItem> items;
  final int initialIndex;
  final String title;
  const _FullMediaPage({
    required this.items,
    required this.initialIndex,
    required this.title,
  });

  @override
  State<_FullMediaPage> createState() => _FullMediaPageState();
}

class _FullMediaPageState extends State<_FullMediaPage> {
  late final PageController _pc =
  PageController(initialPage: widget.initialIndex);

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          PageView.builder(
            controller: _pc,
            itemCount: widget.items.length,
            itemBuilder: (_, i) {
              final _MediaItem m = widget.items[i];
              if (m.isVideo) {
                return Center(
                  child: _VideoView(
                    key: ValueKey('full_${m.url}'),
                    url: m.url,
                    autoPlay: true,
                    showControls: true,
                  ),
                );
              }
              return InteractiveViewer(
                minScale: 1,
                maxScale: 4,
                child: Center(child: _PhotoView(url: m.url, fit: false)),
              );
            },
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
              child: Row(
                children: [
                  _CircleButton(
                    icon: Icons.close_rounded,
                    tooltip: 'Close',
                    onTap: () => Navigator.of(context).maybePop(),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      widget.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _C.text,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// SMALL WIDGETS
// =============================================================================
class _ModeChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  const _ModeChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: selected ? _C.accent.withOpacity(.25) : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: selected ? _C.mint : _C.muted),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  color: selected ? _C.text : _C.muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CircleButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  const _CircleButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.black.withOpacity(.45),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Icon(icon, color: _C.text, size: 22),
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool leading;
  final VoidCallback onTap;
  const _NavButton({
    required this.icon,
    required this.label,
    required this.leading,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final List<Widget> children = [
      if (leading) Icon(icon, color: _C.mint, size: 22),
      if (leading) const SizedBox(width: 6),
      Text(
        label,
        style: const TextStyle(
          color: _C.text,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
      ),
      if (!leading) const SizedBox(width: 6),
      if (!leading) Icon(icon, color: _C.mint, size: 22),
    ];

    return _Glass(
      radius: 16,
      padding: EdgeInsets.zero,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(mainAxisSize: MainAxisSize.min, children: children),
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool isLink;
  final VoidCallback? onTap;
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.isLink = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bool missing = value == _noData;

    final Widget content = Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(icon, size: 18, color: _C.mint),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: _C.muted,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                SelectableText(
                  value,
                  style: TextStyle(
                    color: missing ? _C.muted : (isLink ? _C.mint : _C.text),
                    fontSize: 14,
                    height: 1.4,
                    fontWeight: FontWeight.w600,
                    fontStyle: missing ? FontStyle.italic : FontStyle.normal,
                    decoration:
                    isLink ? TextDecoration.underline : TextDecoration.none,
                  ),
                ),
              ],
            ),
          ),
          if (onTap != null) ...[
            const SizedBox(width: 8),
            const Icon(Icons.open_in_new_rounded, size: 16, color: _C.mint),
          ],
        ],
      ),
    );

    return Column(
      children: [
        onTap == null
            ? content
            : Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onTap,
            child: content,
          ),
        ),
        const Divider(height: 1, color: _C.border),
      ],
    );
  }
}

/// Refresh button for the home screen. Spins while the data reloads from the
/// API and ignores taps during a reload.
class _RefreshButton extends StatelessWidget {
  final bool loading;
  final VoidCallback onTap;
  const _RefreshButton({required this.loading, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Refresh',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: loading ? null : onTap,
          child: Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: _C.surface.withOpacity(.6),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: loading ? _C.accent.withOpacity(.6) : _C.border,
              ),
            ),
            child: Center(
              child: loading
                  ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: _C.accent,
                ),
              )
                  : const Icon(Icons.refresh_rounded,
                  color: _C.mint, size: 22),
            ),
          ),
        ),
      ),
    );
  }
}

/// "9:05 AM" style time for the last-updated label.
String _timeText(DateTime d) {
  final int hour12 = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final String minute = d.minute.toString().padLeft(2, '0');
  final String period = d.hour >= 12 ? 'PM' : 'AM';
  return '$hour12:$minute $period';
}

class _Glass extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final double radius;

  const _Glass({
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.radius = 24,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: _C.surface.withOpacity(.6),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Colors.white.withOpacity(.06), Colors.transparent],
            ),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: _C.border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(.3),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final IconData icon;
  final String text;
  const _StatChip({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(.04),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(.07)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: _C.mint, size: 16),
          const SizedBox(width: 7),
          Text(
            text,
            style: const TextStyle(
              color: _C.text,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _FloatingIcon extends StatefulWidget {
  final IconData icon;
  final double size;
  const _FloatingIcon({required this.icon, this.size = 56});

  @override
  State<_FloatingIcon> createState() => _FloatingIconState();
}

class _FloatingIconState extends State<_FloatingIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, child) => Transform.translate(
        offset: Offset(0, -6 * _ctrl.value),
        child: child,
      ),
      child: Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          color: _C.surface,
          borderRadius: BorderRadius.circular(widget.size * .3),
          border: Border.all(color: _C.accent.withOpacity(.35)),
          boxShadow: [
            BoxShadow(
              color: _C.accent.withOpacity(.22),
              blurRadius: 30,
            ),
          ],
        ),
        child: Icon(
          widget.icon,
          color: _C.mint,
          size: widget.size * .46,
        ),
      ),
    );
  }
}

class _Entrance extends StatelessWidget {
  final int index;
  final Widget child;
  const _Entrance({required this.index, required this.child});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 380 + (index * 80).clamp(0, 400)),
      curve: Curves.easeOutCubic,
      builder: (context, v, ch) => Opacity(
        opacity: v.clamp(0.0, 1.0).toDouble(),
        child: Transform.translate(
          offset: Offset(0, (1 - v) * 18),
          child: ch,
        ),
      ),
      child: child,
    );
  }
}