import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../../../marketplace/marketplace.dart';
import '../../../marketplace/marketplace_ui.dart';

/// Two photo-card rows with independent movement and a half-card scroll hint.
class HomeCategoryCarousel extends StatelessWidget {
  const HomeCategoryCarousel({
    super.key,
    required this.categories,
    required this.onSelected,
    this.animate = true,
  });
  final List<MarketplaceCategory> categories;
  final ValueChanged<MarketplaceCategory> onSelected;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final midpoint = (categories.length / 2).ceil();
    final rows = [categories.take(midpoint), categories.skip(midpoint)];
    return LayoutBuilder(
      builder: (context, bounds) {
        final largeText = MediaQuery.textScalerOf(context).scale(17) > 27;
        final columns = largeText
            ? (bounds.maxWidth >= 580 ? 2.0 : 1.5)
            : bounds.maxWidth >= 900
            ? 4.5
            : bounds.maxWidth >= 580
            ? 3.5
            : 2.5;
        final gap = (columns.ceil() - 1) * 14;
        final width = (bounds.maxWidth - gap) / columns;
        final height = largeText ? 210.0 : (width * 1.15).clamp(144.0, 190.0);
        return Column(
          children: [
            for (var i = 0; i < rows.length; i++)
              if (rows[i].isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: _MovingCategoryRow(
                    key: ValueKey('home-category-row-$i'),
                    categories: rows[i].toList(),
                    width: width,
                    height: height,
                    reverse: i.isOdd,
                    animate: animate,
                    onSelected: onSelected,
                  ),
                ),
          ],
        );
      },
    );
  }
}

class _MovingCategoryRow extends StatefulWidget {
  const _MovingCategoryRow({
    super.key,
    required this.categories,
    required this.width,
    required this.height,
    required this.reverse,
    required this.animate,
    required this.onSelected,
  });
  final List<MarketplaceCategory> categories;
  final double width, height;
  final bool reverse, animate;
  final ValueChanged<MarketplaceCategory> onSelected;
  @override
  State<_MovingCategoryRow> createState() => _MovingCategoryRowState();
}

class _MovingCategoryRowState extends State<_MovingCategoryRow>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final _scroll = ScrollController(keepScrollOffset: false);
  late final Ticker _ticker;
  Timer? _resume;
  Duration? _lastTick;
  late double _direction;
  bool _paused = false, _foreground = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _direction = widget.reverse ? -1 : 1;
    _ticker = createTicker(_tick);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      if (widget.reverse &&
          widget.animate &&
          !MediaQuery.disableAnimationsOf(context)) {
        _scroll.jumpTo(_scroll.position.maxScrollExtent);
      }
      _syncMotion();
    });
  }

  bool get _canAnimate =>
      widget.animate &&
      _foreground &&
      !_paused &&
      !MediaQuery.disableAnimationsOf(context) &&
      TickerMode.valuesOf(context).enabled;

  void _syncMotion() {
    if (_canAnimate) {
      if (!_ticker.isActive) _ticker.start();
    } else if (_ticker.isActive) {
      _ticker.stop();
    }
    _lastTick = null;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncMotion();
  }

  @override
  void didUpdateWidget(covariant _MovingCategoryRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncMotion();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _syncMotion();
  }

  void _tick(Duration elapsed) {
    final previous = _lastTick;
    _lastTick = elapsed;
    if (previous == null ||
        !_scroll.hasClients ||
        _scroll.position.maxScrollExtent <= 0 ||
        _scroll.position.isScrollingNotifier.value) {
      return;
    }
    final seconds = ((elapsed - previous).inMicroseconds / 1000000).clamp(
      0.0,
      .05,
    );
    final maximum = _scroll.position.maxScrollExtent;
    final next = (_scroll.offset + _direction * widget.width * .15 * seconds)
        .clamp(0.0, maximum);
    if (next >= maximum) _direction = -1;
    if (next <= 0) _direction = 1;
    _scroll.jumpTo(next);
  }

  void _pause() {
    _resume?.cancel();
    _paused = true;
    _syncMotion();
  }

  void _resumeLater() {
    _resume?.cancel();
    _resume = Timer(const Duration(seconds: 2), () {
      if (!mounted) return;
      _paused = false;
      _syncMotion();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _resume?.cancel();
    _ticker.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MouseRegion(
    onEnter: (_) => _pause(),
    onExit: (_) => _resumeLater(),
    child: Focus(
      onFocusChange: (focused) => focused ? _pause() : _resumeLater(),
      child: Listener(
        onPointerDown: (_) => _pause(),
        onPointerUp: (_) => _resumeLater(),
        onPointerCancel: (_) => _resumeLater(),
        child: SizedBox(
          height: widget.height,
          child: SingleChildScrollView(
            controller: _scroll,
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0; i < widget.categories.length; i++) ...[
                  if (i > 0) const SizedBox(width: 14),
                  SizedBox(
                    width: widget.width,
                    child: MarketplaceCategoryCard(
                      category: widget.categories[i],
                      compact: widget.width < 190,
                      onTap: () => widget.onSelected(widget.categories[i]),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
