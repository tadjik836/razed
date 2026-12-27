import 'package:flutter/material.dart';

import '../app_state.dart';
import 'common.dart';

/// Полоса вкладок для широкого окна (Windows).
class TabStrip extends StatelessWidget {
  const TabStrip({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = app.palette;

    return Container(
      height: 44,
      color: p.background,
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 0),
      child: Row(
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
