import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';

import '../app_state.dart';
import 'common.dart';

/// Полоса вкладок для широкого окна (Windows) с кнопками управления безрамочным окном.
class TabStrip extends StatelessWidget {
  const TabStrip({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = app.palette;
    final isWindows = !kIsWeb && Platform.isWindows;

    final tabsSection = Row(
      children: [
        Flexible(
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            shrinkWrap: true,
            itemCount: app.tabs.length,
            itemBuilder: (context, i) => _TabChip(
              tab: app.tabs[i],
              selected: i == app.current,
              onTap: () => app.selectTab(i),
              onClose: () => app.closeTab(i),
            ),
          ),
        ),
        ToolButton(
          icon: Icons.add_rounded,
          tooltip: 'Новая вкладка (Ctrl+T)',
          onPressed: () => app.newTab(),
        ),
      ],
    );

    final content = isWindows
        ? Stack(
            children: [
              const Positioned.fill(
                child: DragToMoveArea(child: SizedBox.expand()),
              ),
              Row(
                children: [
                  Expanded(child: tabsSection),
                  const _WindowControls(),
                ],
              ),
            ],
          )
        : tabsSection;

    return Container(
      height: 44,
      color: p.background,
      padding: EdgeInsets.fromLTRB(8, 6, isWindows ? 0 : 8, 0),
      child: content,
    );
  }
}

class _WindowControls extends StatefulWidget {
  const _WindowControls();

  @override
  State<_WindowControls> createState() => _WindowControlsState();
}

class _WindowControlsState extends State<_WindowControls> with WindowListener {
  bool _maximized = false;

  @override
  void initState() {
    super.initState();
    windowManager.addListener(this);
    _syncMaximized();
  }

  @override
  void dispose() {
    windowManager.removeListener(this);
    super.dispose();
  }

  Future<void> _syncMaximized() async {
    final max = await windowManager.isMaximized();
    if (mounted) setState(() => _maximized = max);
  }

  @override
  void onWindowMaximize() {
    if (mounted) setState(() => _maximized = true);
  }

  @override
  void onWindowUnmaximize() {
    if (mounted) setState(() => _maximized = false);
  }

  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).palette;
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _WinBtn(
          tooltip: 'Свернуть',
          icon: Icons.remove_rounded,
          color: p.muted,
          hoverBg: p.surfaceHigh,
          hoverFg: p.text,
          onTap: () => windowManager.minimize(),
        ),
        _WinBtn(
          tooltip: _maximized ? 'Восстановить' : 'Развернуть',
          icon: _maximized ? Icons.filter_none_rounded : Icons.crop_square_rounded,
          iconSize: _maximized ? 13 : 15,
          color: p.muted,
          hoverBg: p.surfaceHigh,
          hoverFg: p.text,
          onTap: () async {
            if (_maximized) {
              await windowManager.unmaximize();
            } else {
              await windowManager.maximize();
            }
          },
        ),
        _WinBtn(
          tooltip: 'Закрыть',
          icon: Icons.close_rounded,
          color: p.muted,
          hoverBg: const Color(0xFFE5484D),
          hoverFg: const Color(0xFFFFFFFF),
          onTap: () => windowManager.close(),
        ),
      ],
    );
  }
}

class _WinBtn extends StatefulWidget {
  const _WinBtn({
    required this.tooltip,
    required this.icon,
    required this.color,
    required this.hoverBg,
    required this.hoverFg,
    required this.onTap,
    this.iconSize = 17,
  });

  final String tooltip;
  final IconData icon;
  final Color color;
  final Color hoverBg;
  final Color hoverFg;
  final VoidCallback onTap;
  final double iconSize;

  @override
  State<_WinBtn> createState() => _WinBtnState();
}

class _WinBtnState extends State<_WinBtn> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            width: 44,
            alignment: Alignment.center,
            color: _hover ? widget.hoverBg : Colors.transparent,
            child: Icon(
              widget.icon,
              size: widget.iconSize,
              color: _hover ? widget.hoverFg : widget.color,
            ),
          ),
        ),
      ),
    );
  }
}

class _TabChip extends StatefulWidget {
  const _TabChip({
    required this.tab,
    required this.selected,
    required this.onTap,
    required this.onClose,
  });

  final BrowserTab tab;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onClose;

  @override
  State<_TabChip> createState() => _TabChipState();
}

class _TabChipState extends State<_TabChip> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).palette;
    final tab = widget.tab;
    final bg = widget.selected
        ? p.surface
        : (_hover ? p.surface.withValues(alpha: 0.5) : Colors.transparent);

    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        onTertiaryTapUp: (_) => widget.onClose(), // средняя кнопка мыши
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          width: 210,
          margin: const EdgeInsets.only(right: 2),
          padding: const EdgeInsets.only(left: 12, right: 4),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
          ),
          child: Row(
            children: [
              if (tab.isLoading)
                SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 1.8, color: p.accent),
                )
              else
                SiteBadge(url: tab.url, home: tab.isHome, size: 16),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  tab.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: widget.selected ? p.text : p.muted,
                    fontSize: 13,
                    fontWeight: widget.selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
              if (widget.selected || _hover)
                InkResponse(
                  onTap: widget.onClose,
                  radius: 14,
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: Icon(Icons.close_rounded, size: 15, color: p.muted),
                  ),
                )
              else
                const SizedBox(width: 27),
            ],
          ),
        ),
      ),
    );
  }
}
