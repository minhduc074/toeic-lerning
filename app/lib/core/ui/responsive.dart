import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final webPlatformProvider = Provider<bool>((_) => kIsWeb);

/// Wide 16:9 navigation layout starts at 900 px (design-lab media query).
bool isWideLayout(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= 900;

/// Two-pane practice split starts slightly earlier (DESIGN §19 web split).
bool usePracticeSplit(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= 840;

bool isCompactPhone(BuildContext context) =>
    MediaQuery.sizeOf(context).width < 390;

double horizontalPagePadding(BuildContext context) {
  final width = MediaQuery.sizeOf(context).width;
  if (width >= 1200) return 28;
  if (width >= 900) return 24;
  return 16;
}

/// Centers wide content without letting long text lines stretch too far.
class ContentMaxWidth extends StatelessWidget {
  const ContentMaxWidth({
    super.key,
    required this.child,
    this.maxWidth = 1120,
    this.padding,
  });

  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: Padding(
        padding:
            padding ??
            EdgeInsets.symmetric(horizontal: horizontalPagePadding(context)),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: child,
        ),
      ),
    );
  }
}
