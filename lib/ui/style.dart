import 'package:flutter/material.dart';

/// Rocky Run colour palette and shared text/button styles.
///
/// Look: warm cream panels with a thick brown outline and a solid "3D" base
/// shadow (no blurred shadows: cheaper to draw on phones), chunky rounded
/// buttons and the Lilita One game font.
const kAccent = Color(0xFFFF8A3D); // Rocky orange (buttons, highlights)
const kPeach = Color(0xFFFFB38F); // light orange text on dark backgrounds
const kGold = Color(0xFFFFE066);
const kPanelDark = Color(0xF22B1712);
const kInk = Color(0xFF3A1E14); // dark brown text on light cards
const kBrown = Color(0xFF5A2E1C); // outlines and base shadows
const kCream = Color(0xFFFFF6E6); // panels and chips
const kCreamDeep = Color(0xFFFFE9CC); // tiles inside a cream panel
const kMuted = Color(0xFF7A5038); // secondary text on cream (4.5:1+)
const kHeart = Color(0xFFF0503E);
const kSun = Color(0xFFFFD45C);

/// Bundled display font (assets/fonts/LilitaOne-Regular.ttf, OFL licence).
const kGameFont = 'LilitaOne';

const List<Shadow> _outline = [
  Shadow(color: kBrown, offset: Offset(0, 3)),
  Shadow(color: kBrown, offset: Offset(2, 0)),
  Shadow(color: kBrown, offset: Offset(-2, 0)),
  Shadow(color: kBrown, offset: Offset(0, -2)),
];

/// Game-style label. On cards it is plain dark text; [outline] gives light
/// text a thick brown outline so it reads over the sky (banners).
Text gameLabel(String text, double size, {Color color = kInk, bool outline = false}) {
  final light = color.computeLuminance() > 0.45;
  return Text(
    text,
    textAlign: TextAlign.center,
    style: TextStyle(
      fontFamily: kGameFont,
      color: color,
      fontSize: size,
      letterSpacing: 0.8,
      height: 1.15,
      shadows: outline
          ? _outline
          : light
              ? const [Shadow(color: Color(0x99000000), offset: Offset(1.5, 2))]
              : null,
    ),
  );
}

/// Cream panel with a brown outline and a solid base shadow.
BoxDecoration creamPanel({double radius = 24, double border = 3.5, double base = 6}) =>
    BoxDecoration(
      color: kCream,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: kBrown, width: border),
      boxShadow: [BoxShadow(color: kBrown, offset: Offset(0, base))],
    );

/// Small HUD chip (score, bones, hearts).
const BoxDecoration kChip = BoxDecoration(
  color: kCream,
  borderRadius: BorderRadius.all(Radius.circular(18)),
  border: Border.fromBorderSide(BorderSide(color: kBrown, width: 3)),
  boxShadow: [BoxShadow(color: kBrown, offset: Offset(0, 4))],
);

final ButtonStyle outlinedOnDark = OutlinedButton.styleFrom(
  foregroundColor: Colors.white,
  side: const BorderSide(color: kPeach, width: 2),
);

final ButtonStyle accentFilled = FilledButton.styleFrom(
  backgroundColor: kAccent,
  foregroundColor: Colors.white,
  elevation: 0,
  textStyle: const TextStyle(fontFamily: kGameFont, fontSize: 16, letterSpacing: 0.6),
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(22),
    side: const BorderSide(color: kBrown, width: 2.5),
  ),
);

/// Big chunky PLAY button on the title screen.
final ButtonStyle bigPlayButton = FilledButton.styleFrom(
  backgroundColor: const Color(0xFF4CC26A),
  foregroundColor: Colors.white,
  elevation: 0,
  padding: const EdgeInsets.symmetric(horizontal: 44, vertical: 16),
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(26),
    side: const BorderSide(color: kBrown, width: 3),
  ),
  textStyle: const TextStyle(fontFamily: kGameFont, fontSize: 26, letterSpacing: 1.5),
);

/// Chunky game button: coloured pill, brown outline and a solid base that
/// "presses in" while held.
class ChunkyButton extends StatefulWidget {
  const ChunkyButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.color = kAccent,
    this.textColor = Colors.white,
    this.fontSize = 18,
    this.padding = const EdgeInsets.symmetric(horizontal: 22, vertical: 11),
    this.expand = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color color;
  final Color textColor;
  final double fontSize;
  final EdgeInsets padding;
  final bool expand; // fill the available width

  @override
  State<ChunkyButton> createState() => _ChunkyButtonState();
}

class _ChunkyButtonState extends State<ChunkyButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.all(Radius.circular(26));
    final base = _down ? 1.0 : 5.0;
    final content = Row(
      mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.icon != null) ...[
          Icon(widget.icon, color: widget.textColor, size: widget.fontSize + 4),
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Text(
            widget.label,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: kGameFont,
              fontSize: widget.fontSize,
              color: widget.textColor,
              letterSpacing: 0.6,
            ),
          ),
        ),
      ],
    );
    return AnimatedContainer(
      duration: const Duration(milliseconds: 70),
      margin: EdgeInsets.only(top: 5 - base, bottom: base),
      decoration: BoxDecoration(
        color: widget.onPressed == null ? widget.color.withValues(alpha: 0.5) : widget.color,
        borderRadius: radius,
        border: Border.all(color: kBrown, width: 3),
        boxShadow: [BoxShadow(color: kBrown, offset: Offset(0, base))],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: radius,
          onTap: widget.onPressed,
          onHighlightChanged: (v) => setState(() => _down = v),
          child: Padding(padding: widget.padding, child: content),
        ),
      ),
    );
  }
}

/// Round chunky icon button (pause, sound, settings, help).
class ChunkyIconButton extends StatefulWidget {
  const ChunkyIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    required this.tooltip,
    this.color = kCream,
    this.iconColor = kBrown,
    this.size = 46,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String tooltip;
  final Color color;
  final Color iconColor;
  final double size;

  @override
  State<ChunkyIconButton> createState() => _ChunkyIconButtonState();
}

class _ChunkyIconButtonState extends State<ChunkyIconButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final base = _down ? 1.0 : 4.0;
    return Tooltip(
      message: widget.tooltip,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 70),
        width: widget.size,
        height: widget.size,
        margin: EdgeInsets.only(top: 4 - base, bottom: base),
        decoration: BoxDecoration(
          color: widget.color,
          shape: BoxShape.circle,
          border: Border.all(color: kBrown, width: 3),
          boxShadow: [BoxShadow(color: kBrown, offset: Offset(0, base))],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: widget.onPressed,
            onHighlightChanged: (v) => setState(() => _down = v),
            child: Center(
              child: Icon(widget.icon, color: widget.iconColor, size: widget.size * 0.5),
            ),
          ),
        ),
      ),
    );
  }
}
