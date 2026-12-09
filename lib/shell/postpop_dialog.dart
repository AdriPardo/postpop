import 'package:material_ui/material_ui.dart';

import 'package:postpop/shell/postpop_colors.dart';
import 'package:postpop/shell/postpop_primary_button.dart';
import 'package:postpop/shell/postpop_widgets.dart';

/// One button of a [PostPopDialog].
class PostPopDialogAction {
  const PostPopDialogAction({
    required this.label,
    required this.onPressed,
    this.tone = ButtonTone.night,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final ButtonTone tone;
  final IconData? icon;
}

/// The game's popup: a night card with a round colored badge on top, a
/// title, a body, and chunky buttons stacked with the main one first.
class PostPopDialog extends StatelessWidget {
  const PostPopDialog({
    required this.icon,
    required this.title,
    required this.actions,
    this.color = PostPopColors.sun,
    this.message,
    this.content,
    super.key,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String? message;

  /// Shown under [message], e.g. a text field or option buttons.
  final Widget? content;

  /// Main action first.
  final List<PostPopDialogAction> actions;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.transparent,
      shape: const RoundedRectangleBorder(),
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Reveal(
          pop: true,
          offset: 0,
          duration: const Duration(milliseconds: 260),
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.topCenter,
            children: <Widget>[
              Container(
                margin: const EdgeInsets.only(top: 34),
                padding: const EdgeInsets.fromLTRB(20, 46, 20, 18),
                decoration: BoxDecoration(
                  color: PostPopColors.surface,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: color, width: 2.5),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: color.withValues(alpha: 0.25),
                      blurRadius: 30,
                    ),
                    const BoxShadow(
                      color: Color(0x99000000),
                      blurRadius: 24,
                      offset: Offset(0, 12),
                    ),
                  ],
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: PostPopColors.cream,
                          fontSize: 23,
                          fontWeight: FontWeight.w900,
                          height: 1.15,
                        ),
                      ),
                      if (message != null) ...<Widget>[
                        const SizedBox(height: 10),
                        Text(
                          message!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: PostPopColors.mist,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            height: 1.4,
                          ),
                        ),
                      ],
                      if (content != null) ...<Widget>[
                        const SizedBox(height: 14),
                        content!,
                      ],
                      const SizedBox(height: 18),
                      for (var i = 0; i < actions.length; i++) ...<Widget>[
                        if (i > 0) const SizedBox(height: 8),
                        ChunkyButton(
                          label: actions[i].label,
                          icon: actions[i].icon,
                          tone: actions[i].tone,
                          height: i == 0 ? 54 : 48,
                          fontSize: i == 0 ? 18 : 16,
                          onPressed: actions[i].onPressed,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: Border.all(color: PostPopColors.surface, width: 5),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: color.withValues(alpha: 0.5),
                      blurRadius: 16,
                    ),
                  ],
                ),
                child: Icon(icon, color: PostPopColors.ink, size: 34),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shows a [PostPopDialog] over a dimmed night backdrop.
Future<T?> showPostPopDialog<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool dismissible = true,
}) {
  return showDialog<T>(
    context: context,
    barrierDismissible: dismissible,
    barrierColor: const Color(0xB30B1028),
    builder: builder,
  );
}

/// The game's text field: rounded, dark, sunny when focused.
InputDecoration postPopInputDecoration({String? errorText, String? hint}) {
  OutlineInputBorder border(Color color, [double width = 2]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: color, width: width),
      );
  return InputDecoration(
    filled: true,
    fillColor: PostPopColors.inkDeep,
    hintText: hint,
    hintStyle: const TextStyle(color: PostPopColors.mist),
    errorText: errorText,
    errorStyle: const TextStyle(
      color: PostPopColors.coral,
      fontWeight: FontWeight.w800,
    ),
    counterStyle: const TextStyle(
      color: PostPopColors.mist,
      fontWeight: FontWeight.w700,
    ),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    enabledBorder: border(PostPopColors.stroke),
    focusedBorder: border(PostPopColors.sun, 2.5),
    errorBorder: border(PostPopColors.coral),
    focusedErrorBorder: border(PostPopColors.coral, 2.5),
  );
}
