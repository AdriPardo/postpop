import 'package:material_ui/material_ui.dart';

import 'package:postpop/game/postpop_playfield.dart';
import 'package:postpop/game/presentation.dart';
import 'package:postpop/rules/object_color.dart';
import 'package:postpop/progression/cosmetics.dart';
import 'package:postpop/shell/strings.dart';
import 'package:postpop/shell/postpop_colors.dart';
import 'package:postpop/shell/postpop_widgets.dart';

/// Small preview of a cosmetic: theme colors, a parcel style, a crane, or a
/// sky pattern.
class CosmeticPreview extends StatelessWidget {
  const CosmeticPreview({required this.cosmetic, super.key});

  final Cosmetic cosmetic;

  @override
  Widget build(BuildContext context) {
    switch (cosmetic.slot) {
      case CosmeticSlot.theme:
        final ThemeColors? colors = themeColors[cosmetic.id];
        if (colors == null) {
          return const SizedBox(width: 48, height: 48);
        }
        return Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: PostPopColors.cream, width: 2),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: <Color>[colors.background, colors.backgroundBottom],
            ),
          ),
          alignment: Alignment.center,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: <Widget>[
              for (var i = 2; i >= 0; i--)
                Container(
                  width: 14.0 + i * 5,
                  height: 7,
                  decoration: BoxDecoration(
                    color: PostPopColors.sorting[i],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              Container(
                width: 34,
                height: 6,
                margin: const EdgeInsets.only(bottom: 6),
                color: colors.rail,
              ),
            ],
          ),
        );
      case CosmeticSlot.objectSkin:
        return SizedBox(
          width: 48,
          height: 48,
          child: CustomPaint(painter: _ShapePainter(cosmetic.id)),
        );
      case CosmeticSlot.container:
        final bool slim = cosmetic.id == CosmeticIds.containerSlim;
        return Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: PostPopColors.surfaceHigh,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: <Widget>[
              const SizedBox(height: 8),
              Container(
                height: slim ? 3 : 7,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                color: PostPopColors.sun,
              ),
              Container(width: 2, height: 14, color: PostPopColors.mist),
              Container(
                width: 22,
                height: 10,
                decoration: BoxDecoration(
                  color: PostPopColors.sorting[1],
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ],
          ),
        );
      case CosmeticSlot.title:
        return Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: PostPopColors.surfaceHigh,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: PostPopColors.sun, width: 2),
          ),
          child: Icon(
            cosmetic.coinPrice != null
                ? Icons.workspace_premium_rounded
                : cosmetic.achievementId != null
                ? Icons.emoji_events_rounded
                : Icons.military_tech_rounded,
            color: PostPopColors.sun,
          ),
        );
      case CosmeticSlot.background:
        return Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: PostPopColors.surfaceHigh,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(switch (cosmetic.id) {
            CosmeticIds.backgroundDots => Icons.more_vert_rounded,
            CosmeticIds.backgroundStripe => Icons.view_week_rounded,
            _ => Icons.crop_portrait_rounded,
          }, color: PostPopColors.mist),
        );
    }
  }
}

class _ShapePainter extends CustomPainter {
  _ShapePainter(this.id);

  final String id;

  @override
  void paint(Canvas canvas, Size size) {
    final ObjectShape shape = switch (id) {
      CosmeticIds.skinRound => ObjectShape.box,
      CosmeticIds.skinDiamond => ObjectShape.postcard,
      CosmeticIds.skinHexagon => ObjectShape.stamp,
      CosmeticIds.skinStar => ObjectShape.gift,
      _ => ObjectShape.envelope,
    };
    final double h = size.height * 0.34;
    for (var i = 0; i < 2; i++) {
      final double w = size.width * (i == 0 ? 0.95 : 0.8);
      ParcelArt.draw(
        canvas,
        Rect.fromLTWH(
          (size.width - w) / 2,
          size.height - h * (i + 1) - 4,
          w,
          h,
        ),
        shape,
        i == 0 ? ObjectColor.red : ObjectColor.blue,
        ObjectKind.normal,
      );
    }
  }

  @override
  bool shouldRepaint(_ShapePainter oldDelegate) => oldDelegate.id != id;
}

/// One cosmetic row with its preview, name, detail, and action.
class CosmeticTile extends StatelessWidget {
  const CosmeticTile({
    required this.cosmetic,
    required this.action,
    this.highlight = false,
    this.onTap,
    this.detail,
    super.key,
  });

  /// Replaces the cosmetic's own detail line, e.g. with how to unlock it.
  final String? detail;

  final Cosmetic cosmetic;
  final Widget action;
  final bool highlight;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final Strings s = Strings.of(context);
    return PostPopCard(
      padding: const EdgeInsets.all(12),
      border: highlight ? PostPopColors.sun : null,
      onTap: onTap,
      child: Row(
        children: <Widget>[
          CosmeticPreview(cosmetic: cosmetic),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  s.cosmeticName(cosmetic),
                  style: const TextStyle(
                    color: PostPopColors.cream,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  detail ?? s.cosmeticDetail(cosmetic),
                  style: const TextStyle(
                    color: PostPopColors.mist,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          action,
        ],
      ),
    );
  }
}

String slotTitle(Strings s, CosmeticSlot slot) {
  return switch (slot) {
    CosmeticSlot.theme => s.themes,
    CosmeticSlot.objectSkin => s.skins,
    CosmeticSlot.container => s.containers,
    CosmeticSlot.background => s.backgrounds,
    CosmeticSlot.title => s.titles,
  };
}
