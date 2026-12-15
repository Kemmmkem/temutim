import 'package:flutter/material.dart';

import 'temutim_design_system.dart';

const homeRed = Color(0xFFCE263F),
    homeInk = Color(0xFF132238),
    homeMuted = Color(0xFF657080),
    homeSurface = Color(0xFFF7F7F8),
    homeBorder = Color(0xFFEEEDEF),
    homePink = Color(0xFFFFF4F6);
const homeCardShadowColor = temutimCardShadowColor;

BoxDecoration homeCardDecoration({
  bool compact = false,
  bool large = false,
  Color borderColor = temutimCardBorderColor,
  List<BoxShadow>? boxShadow,
}) => temutimCardDecoration(
  compact: compact,
  large: large,
  borderColor: borderColor,
  boxShadow: boxShadow,
);

RoundedRectangleBorder homeCardShape({
  bool compact = false,
  bool large = false,
  Color borderColor = temutimCardBorderColor,
}) =>
    temutimCardShape(compact: compact, large: large, borderColor: borderColor);

Widget studentIcon(String name, double size, {Color color = homeInk}) =>
    Image.asset(
      'assets/temutim/profile-$name.png',
      width: size,
      height: size,
      color: color,
      excludeFromSemantics: true,
    );

class StudentNavigation extends StatefulWidget {
  const StudentNavigation({
    super.key,
    required this.selected,
    required this.onSelected,
    required this.scale,
    this.enabledTabs = const {'Beranda', 'Lomba', 'Tim', 'Profil'},
    this.showInvitationShortcut = true,
    this.invitationCount = 0,
  });

  final String selected;
  final ValueChanged<String> onSelected;
  final double scale;
  final Set<String> enabledTabs;
  final bool showInvitationShortcut;
  final int invitationCount;

  @override
  State<StudentNavigation> createState() => _StudentNavigationState();
}

class _StudentNavigationState extends State<StudentNavigation> {
  final LayerLink _shortcutLink = LayerLink();
  final OverlayPortalController _shortcutController = OverlayPortalController();

  @override
  void initState() {
    super.initState();
    if (widget.showInvitationShortcut) _shortcutController.show();
  }

  @override
  void didUpdateWidget(covariant StudentNavigation oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.showInvitationShortcut == oldWidget.showInvitationShortcut) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.showInvitationShortcut) {
        _shortcutController.show();
      } else {
        _shortcutController.hide();
      }
    });
  }

  @override
  Widget build(BuildContext context) => OverlayPortal(
    controller: _shortcutController,
    overlayChildBuilder: (context) => UnconstrainedBox(
      alignment: Alignment.topLeft,
      child: CompositedTransformFollower(
        link: _shortcutLink,
        showWhenUnlinked: false,
        targetAnchor: Alignment.topRight,
        followerAnchor: Alignment.bottomRight,
        offset: Offset(-20 * widget.scale, -10 * widget.scale),
        child: _invitationShortcut(),
      ),
    ),
    child: CompositedTransformTarget(
      link: _shortcutLink,
      child: Container(
        key: const ValueKey('student-navigation'),
        constraints: BoxConstraints(minHeight: 76 * widget.scale),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: homeBorder)),
        ),
        padding: EdgeInsets.symmetric(
          horizontal: 16 * widget.scale,
          vertical: 6 * widget.scale,
        ),
        child: Row(
          children: [
            for (final tab in [
              ('Beranda', 'house'),
              ('Lomba', 'trophy'),
              ('Tim', 'users'),
              ('Profil', 'userround'),
            ])
              Expanded(
                child: Semantics(
                  selected: widget.selected == tab.$1,
                  button: true,
                  enabled: widget.enabledTabs.contains(tab.$1),
                  child: InkWell(
                    key: ValueKey('nav-${tab.$1}'),
                    onTap: widget.enabledTabs.contains(tab.$1)
                        ? () => widget.onSelected(tab.$1)
                        : null,
                    borderRadius: BorderRadius.circular(12 * widget.scale),
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 5 * widget.scale),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 32 * widget.scale,
                            height: 30 * widget.scale,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: widget.selected == tab.$1
                                  ? homePink
                                  : null,
                              borderRadius: BorderRadius.circular(
                                12 * widget.scale,
                              ),
                            ),
                            child: studentIcon(
                              tab.$2,
                              22 * widget.scale,
                              color: widget.selected == tab.$1
                                  ? homeRed
                                  : homeMuted,
                            ),
                          ),
                          SizedBox(height: 6 * widget.scale),
                          Text(
                            tab.$1,
                            style: TextStyle(
                              fontFamily: 'Manrope',
                              fontSize: 11 * widget.scale,
                              height: 16 / 11,
                              fontWeight: FontWeight.w500,
                              color: widget.selected == tab.$1
                                  ? homeRed
                                  : homeMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );

  Widget _invitationShortcut() => Tooltip(
    message: 'Buka undangan masuk',
    child: Semantics(
      label: 'Buka undangan masuk',
      button: true,
      child: SizedBox(
        key: const ValueKey('student-floating-invitations'),
        width: 56 * widget.scale,
        height: 56 * widget.scale,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: ClipOval(
                child: Material(
                  color: homeRed,
                  elevation: 8,
                  shadowColor: homeCardShadowColor,
                  child: InkWell(
                    onTap: () => widget.onSelected('Undangan'),
                    child: Center(
                      child: Image.asset(
                        'assets/temutim/home-mail.png',
                        width: 24 * widget.scale,
                        height: 24 * widget.scale,
                        color: Colors.white,
                        excludeFromSemantics: true,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (widget.invitationCount > 0)
              Positioned(
                top: -2 * widget.scale,
                right: -2 * widget.scale,
                child: Container(
                  key: const ValueKey('student-invitation-badge'),
                  constraints: BoxConstraints(
                    minWidth: 20 * widget.scale,
                    minHeight: 20 * widget.scale,
                  ),
                  padding: EdgeInsets.symmetric(horizontal: 5 * widget.scale),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: widget.invitationCount > 9
                        ? BoxShape.rectangle
                        : BoxShape.circle,
                    borderRadius: widget.invitationCount > 9
                        ? BorderRadius.circular(10 * widget.scale)
                        : null,
                    border: Border.all(
                      color: homeRed,
                      width: 1.5 * widget.scale,
                    ),
                  ),
                  child: Text(
                    widget.invitationCount > 99
                        ? '99+'
                        : '${widget.invitationCount}',
                    style: TextStyle(
                      color: homeRed,
                      fontFamily: 'Manrope',
                      fontSize: 10 * widget.scale,
                      fontWeight: FontWeight.w800,
                      height: 1,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
