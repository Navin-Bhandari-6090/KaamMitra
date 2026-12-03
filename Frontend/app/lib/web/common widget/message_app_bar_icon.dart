import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../common method/unread_message_getx.dart';



// Reusable message icon with an unread badge.
// Put it in any AppBar actions. It loads the count once, and rebuilds only
// its own Obx when the count changes.
class MessageAppBarIcon extends StatefulWidget {
  final String jwt;

  // Opens the chat list. Awaited, so the count refreshes when the user returns.
  final Future<void> Function() onOpen;

  final Color activeColor;
  final Color idleColor;
  final Color badgeColor;
  final Color surfaceColor;
  final Color borderColor;

  const MessageAppBarIcon({
    super.key,
    required this.jwt,
    required this.onOpen,
    this.activeColor = const Color(0xFF34D399),
    this.idleColor = const Color(0xFF8A9A90),
    this.badgeColor = const Color(0xFFEF4444),
    this.surfaceColor = const Color(0xFF162E22),
    this.borderColor = const Color(0xFFE6F4EA),
  });

  @override
  State<MessageAppBarIcon> createState() => _MessageAppBarIconState();
}

class _MessageAppBarIconState extends State<MessageAppBarIcon> {
  late final MessageNotificationGetx _c;

  @override
  void initState() {
    super.initState();
    _c = MessageNotificationGetx.Ensure();
    _c.Init(JwtToken: widget.jwt);

    // Load once after the first frame. Silent: no toast on network issues.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _c.RefreshUnread(context, silent: true);
    });
  }

  Future<void> _open() async {
    await widget.onOpen();
    if (mounted) _c.RefreshUnread(context, silent: true);
  }

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Messages',
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: _open,
        child: SizedBox(
          width: 52,
          height: 48,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              // Only this part rebuilds when the count changes.
              Obx(() {
                final int unread = _c.UnreadTotal.value;
                final bool hasNew = unread > 0;

                return AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: hasNew
                        ? widget.activeColor.withOpacity(.14)
                        : widget.surfaceColor,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: hasNew ? widget.activeColor : widget.borderColor,
                      width: hasNew ? 1.6 : 1.2,
                    ),
                  ),
                  child: Icon(
                    hasNew
                        ? Icons.mark_chat_unread_rounded
                        : Icons.chat_bubble_outline_rounded,
                    color: hasNew ? widget.activeColor : widget.idleColor,
                    size: hasNew ? 24 : 22,
                  ),
                );
              }),

              // Badge: only rebuilt by the same Obx scope.
              Positioned(
                right: 0,
                top: 0,
                child: Obx(() {
                  final int unread = _c.UnreadTotal.value;
                  if (unread <= 0) return const SizedBox.shrink();

                  return Container(
                    constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: widget.badgeColor,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      unread > 99 ? '99+' : '$unread',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  );
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }
}