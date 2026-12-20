import 'package:flutter/material.dart';

import '../app_state.dart';
import '../url_utils.dart';

/// Адресная строка: показывает короткий адрес, а при фокусе — полный,
/// и сразу выделяет его, чтобы можно было начать печатать новый.
class AddressBar extends StatefulWidget {
  const AddressBar({super.key, required this.tab});

  final BrowserTab tab;

  @override
  State<AddressBar> createState() => _AddressBarState();
}

class _AddressBarState extends State<AddressBar> {
  final _controller = TextEditingController();
  FocusNode? _focus;
  int? _tabId;
  String? _shownUrl;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final focus = AppScope.read(context).addressFocus;
    if (_focus != focus) {
      _focus?.removeListener(_onFocusChange);
      _focus = focus..addListener(_onFocusChange);
      _sync(force: true);
    }
  }

  @override
  void didUpdateWidget(covariant AddressBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.tab.id != _tabId || widget.tab.url != _shownUrl) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (widget.tab.id != _tabId) {
          _focus?.unfocus();
          _sync(force: true);
        } else {
          _sync();
        }
      });
    }
  }

  void _onFocusChange() {
    if (!mounted) return;
    if (_focus!.hasFocus) {
      _controller.text = widget.tab.url ?? '';
      _controller.selection =
          TextSelection(baseOffset: 0, extentOffset: _controller.text.length);
    } else {
      _sync(force: true);
    }
    setState(() {});
  }

  void _sync({bool force = false}) {
    final url = widget.tab.url;
    if (!force && url == _shownUrl && widget.tab.id == _tabId) return;
    _tabId = widget.tab.id;
    _shownUrl = url;
    if (_focus?.hasFocus ?? false) return;
    _controller.text = url == null ? '' : prettyUrl(url);
  }

  @override
  void dispose() {
    _focus?.removeListener(_onFocusChange);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = app.palette;
    final focused = _focus?.hasFocus ?? false;
    final secure = isSecure(widget.tab.url);

    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: width == 0 ? BorderSide.none : BorderSide(color: color, width: width),
        );

    return SizedBox(
      height: 40,
      child: TextField(
        controller: _controller,
        focusNode: _focus,
        keyboardType: TextInputType.url,
        textInputAction: TextInputAction.go,
        autocorrect: false,
        enableSuggestions: false,
        maxLines: 1,
        onChanged: (_) => setState(() {}),
        style: TextStyle(color: p.text, fontSize: 14.5),
        cursorColor: p.accent,
        decoration: InputDecoration(
          isDense: true,
          filled: true,
          fillColor: p.surfaceHigh,
          hintText: 'Поиск в ${app.engine.name} или адрес',
          hintStyle: TextStyle(color: p.muted, fontSize: 14.5),
          prefixIcon: Icon(
            focused || widget.tab.isHome
                ? Icons.search_rounded
                : (secure ? Icons.lock_outline_rounded : Icons.info_outline_rounded),
            size: 17,
            color: p.muted,
          ),
          prefixIconConstraints: const BoxConstraints(minWidth: 38, minHeight: 40),
          suffixIcon: focused && _controller.text.isNotEmpty
              ? IconButton(
                  icon: Icon(Icons.close_rounded, size: 17, color: p.muted),
                  onPressed: () => _controller.clear(),
                )
              : null,
          contentPadding: const EdgeInsets.symmetric(vertical: 11, horizontal: 4),
          border: border(p.accent, 0),
          enabledBorder: border(p.accent, 0),
          focusedBorder: border(p.accent, 1.4),
        ),
        onSubmitted: (value) {
          app.open(value);
          _focus?.unfocus();
        },
      ),
    );
  }
}
