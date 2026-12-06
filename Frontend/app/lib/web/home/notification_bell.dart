import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:app/models/NotificationsInfoModel.dart';

import 'package:app/web/common%20method/date_time.dart';

import '../../state management/getx/home/notification_bell_getx.dart';

// =============================================================================
// SHARED PALETTE (same colours as the bookings screen)
// =============================================================================
class NotifColors {
  static const Color bg = Color(0xFF0F1F17);
  static const Color bar = Color(0xFF12261C);
  static const Color surface = Color(0xFF162E22);
  static const Color border = Color(0xFF234232);
  static const Color text = Color(0xFFE6F4EA);
  static const Color muted = Color(0xFF8A9A90);
  static const Color mint = Color(0xFF34D399);
  static const Color accent = Color(0xFF22C55E);
  static const Color alert = Color(0xFFEF4444);
}

const String _noData = 'Data not available';

String _text(String? v) {
  final String t = (v ?? '').trim();
  return (t.isEmpty || t.toLowerCase() == 'null') ? _noData : t;
}

String _date(String? raw) {
  try {
    final String s = (raw ?? '').trim();
    if (s.isEmpty || s.toLowerCase() == 'null') return _noData;
    final String f = formatDateTime(s);
    return f.isEmpty ? _noData : f;
  } catch (_) {
    return _noData;
  }
}

// =============================================================================
// BELL (bookings screen style)
// Normal: muted box, outline bell, no animation.
// New: red border and tint, red bell, red dot, gentle ring.
// =============================================================================
class NotificationBell extends StatefulWidget {
  final bool hasNew;
  final int count;
  final VoidCallback onTap;
  const NotificationBell({
    super.key,
    required this.hasNew,
    required this.count,
    required this.onTap,
  });

  @override
  State<NotificationBell> createState() => _NotificationBellState();
}

class _NotificationBellState extends State<NotificationBell>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool hasNew = widget.hasNew;

    return Tooltip(
      message: hasNew ? 'New notifications' : 'Notifications',
      child: Material(
        color: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: hasNew
                ? NotifColors.alert.withOpacity(0.85)
                : NotifColors.border,
            width: hasNew ? 1.6 : 1.3,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: widget.onTap,
          child: Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: hasNew
                  ? NotifColors.alert.withOpacity(0.10)
                  : NotifColors.surface,
              borderRadius: BorderRadius.circular(12),
              boxShadow: hasNew
                  ? [
                BoxShadow(
                  color: NotifColors.alert.withOpacity(0.35),
                  blurRadius: 14,
                  spreadRadius: 0.5,
                ),
              ]
                  : const [],
            ),
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                AnimatedBuilder(
                  animation: _shake,
                  builder: (context, child) {
                    final double angle =
                    hasNew ? (_shake.value - 0.5) * 0.5 : 0.0;
                    return Transform.rotate(angle: angle, child: child);
                  },
                  child: Icon(
                    hasNew
                        ? Icons.notifications_active_rounded
                        : Icons.notifications_none_rounded,
                    color:
                    hasNew ? NotifColors.alert : NotifColors.muted,
                    size: 21,
                  ),
                ),
                if (hasNew)
                  Positioned(
                    top: 4,
                    right: 6,
                    child: Container(
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: NotifColors.alert,
                        border: Border.all(
                            color: NotifColors.bar, width: 1.6),
                        boxShadow: [
                          BoxShadow(
                            color: NotifColors.alert.withOpacity(0.6),
                            blurRadius: 6,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// NOTIFICATIONS DRAWER: message list from the shared controller
// =============================================================================
class NotificationsDrawerPanel extends StatelessWidget {
  final NotificationCenterGetx c;
  final VoidCallback onClose;
  const NotificationsDrawerPanel({
    super.key,
    required this.c,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final double width = math.min(MediaQuery.sizeOf(context).width * .92, 400);
    return Drawer(
      width: width,
      backgroundColor: NotifColors.bar,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 12, 12),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [NotifColors.accent, NotifColors.mint],
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.notifications_rounded,
                        color: NotifColors.bg, size: 17),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Notifications',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: NotifColors.text,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    icon: const Icon(Icons.close_rounded,
                        color: NotifColors.muted, size: 20),
                    onPressed: onClose,
                  ),
                ],
              ),
            ),
            const Divider(color: NotifColors.border, height: 1),
            Expanded(
              child: Obx(() => _body(context)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _body(BuildContext context) {
    try {
      if (c.isLoading.value && c.notifications.isEmpty) {
        return const Center(
          child: CircularProgressIndicator(
            strokeWidth: 2.2,
            color: NotifColors.accent,
          ),
        );
      }

      if (c.notifications.isEmpty) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.inbox_rounded,
                    color: NotifColors.muted.withOpacity(0.7), size: 30),
                const SizedBox(height: 10),
                const Text(
                  _noData,
                  style: TextStyle(
                    color: NotifColors.text,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (c.loadFailed.value) ...[
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => c.loadAll(context),
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Try again'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: NotifColors.text,
                      side: const BorderSide(color: NotifColors.border),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      }

      return ListView.separated(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 20),
        itemCount: c.notifications.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, i) => _NoteTile(note: c.notifications[i]),
      );
    } catch (_) {
      return const Center(
        child: Text(_noData, style: TextStyle(color: NotifColors.muted)),
      );
    }
  }
}

class _NoteTile extends StatelessWidget {
  final NotificationsInfoModel note;
  const _NoteTile({required this.note});

  @override
  Widget build(BuildContext context) {
    final String message = _text(note.message);
    final bool hasMessage = message != _noData;
    final String dateText = _date(note.date);
    final bool hasDate = dateText != _noData;

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: NotifColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: NotifColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 2),
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: NotifColors.accent.withOpacity(0.14),
              borderRadius: BorderRadius.circular(9),
            ),
            child: const Icon(Icons.campaign_rounded,
                color: NotifColors.mint, size: 15),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  message,
                  style: TextStyle(
                    color: hasMessage ? NotifColors.text : NotifColors.muted,
                    fontSize: 12.8,
                    height: 1.4,
                    fontWeight: FontWeight.w600,
                    fontStyle:
                    hasMessage ? FontStyle.normal : FontStyle.italic,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  dateText,
                  style: TextStyle(
                    color: NotifColors.muted,
                    fontSize: 10.8,
                    fontStyle: hasDate ? FontStyle.normal : FontStyle.italic,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}