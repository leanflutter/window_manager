import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:window_manager/src/widgets/colors.dart';
import 'package:nativeapi/nativeapi.dart' as nativeapi;
import 'package:nativeapi_flutter/nativeapi_flutter.dart' show DragToResizeArea;
import 'package:window_manager/src/native_guard.dart';

final _kIsLinux = !kIsWeb && Platform.isLinux;
final _kIsWindows = !kIsWeb && Platform.isWindows;

/// Draws the border and shadow of a frameless window, and puts native resize
/// handles along its edges.
class VirtualWindowFrame extends StatefulWidget {
  const VirtualWindowFrame({
    super.key,
    required this.child,
    this.window,
    this.borderColor,
  });

  /// The [child] contained by the VirtualWindowFrame.
  final Widget child;

  /// The window border color. Defaults to one matching the platform brightness.
  final Color? borderColor;

  /// The window the resize handles act on. When omitted, resolves the current
  /// window on interaction.
  final nativeapi.Window? window;

  @override
  State<StatefulWidget> createState() => _VirtualWindowFrameState();
}

class _VirtualWindowFrameState extends State<VirtualWindowFrame> {
  // Where [_listenerId] is registered: the given window, or null for the
  // process-wide window manager when the frame follows the current window.
  nativeapi.Window? _subscribedWindow;
  nativeapi.ListenerId? _listenerId;
  bool _isFocused = true;
  bool _isMaximized = false;
  bool _isFullScreen = false;

  @override
  void initState() {
    super.initState();
    _subscribe();
    _readState(notify: false);
  }

  @override
  void didUpdateWidget(covariant VirtualWindowFrame oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.window != widget.window) {
      _unsubscribe();
      _subscribe();
      _readState(notify: false);
    }
  }

  @override
  void dispose() {
    _unsubscribe();
    super.dispose();
  }

  // A frame given its window hears only that window's events, so resizing or
  // focusing another window of a multi-window app does not make every frame
  // query its own window. Without a window it keeps following the current one.
  void _subscribe() {
    final window = widget.window;
    _subscribedWindow = window;
    _listenerId = tryNative(
      () => window != null
          ? window.addListener(_onWindowEvent)
          : nativeapi.WindowManager.instance.addListener(_onWindowEvent),
    );
  }

  void _unsubscribe() {
    final window = _subscribedWindow;
    final listenerId = _listenerId;
    _subscribedWindow = null;
    _listenerId = null;
    if (listenerId == null) return;
    tryNative(
      () => window != null
          ? window.removeListener(listenerId)
          : nativeapi.WindowManager.instance.removeListener(listenerId),
    );
  }

  void _onWindowEvent(nativeapi.WindowEvent event) {
    switch (event) {
      case nativeapi.WindowFocusedEvent():
      case nativeapi.WindowBlurredEvent():
      case nativeapi.WindowMaximizedEvent():
      case nativeapi.WindowRestoredEvent():
      case nativeapi.WindowEnteredFullScreenEvent():
      case nativeapi.WindowExitedFullScreenEvent():
        _readState();
      default:
        break;
    }
  }

  nativeapi.Window? get _window =>
      widget.window ??
      tryNative<nativeapi.Window?>(
        () => nativeapi.WindowManager.instance.getCurrent(),
      );

  // [notify] is false while the framework is about to build anyway, as in
  // initState, where setState is not allowed.
  void _readState({bool notify = true}) {
    final window = _window;
    if (window == null) return;
    final isFocused = window.isFocused;
    final isMaximized = window.isMaximized;
    final isFullScreen = window.isFullScreen;
    if (isFocused == _isFocused &&
        isMaximized == _isMaximized &&
        isFullScreen == _isFullScreen) {
      return;
    }
    if (!notify) {
      _isFocused = isFocused;
      _isMaximized = isMaximized;
      _isFullScreen = isFullScreen;
      return;
    }
    if (!mounted) return;
    setState(() {
      _isFocused = isFocused;
      _isMaximized = isMaximized;
      _isFullScreen = isFullScreen;
    });
  }

  Widget _buildVirtualWindowFrame(BuildContext context) {
    final isFilling = _isMaximized || _isFullScreen;
    final radius = BorderRadius.circular(isFilling ? 0 : 6);
    final borderColor =
        widget.borderColor ??
        (MediaQuery.maybePlatformBrightnessOf(context) == Brightness.dark
            ? kFrameBorderDark
            : kFrameBorderLight);

    // Keep the shadow behind the content. Paint the border over opaque
    // children without adding padding or tinting the child with the shadow.
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: <BoxShadow>[
          if (!isFilling)
            BoxShadow(
              color: kBlack.withValues(alpha: 0.1),
              offset: Offset(0.0, _isFocused ? 4 : 2),
              blurRadius: 6,
            ),
        ],
      ),
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          border: isFilling ? null : Border.all(color: borderColor),
          borderRadius: radius,
        ),
        child: ClipRRect(borderRadius: radius, child: widget.child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isFilling = _isMaximized || _isFullScreen;
    if (_kIsLinux) {
      return DragToResizeArea(
        window: widget.window,
        enableResizeEdges: isFilling ? [] : null,
        child: _buildVirtualWindowFrame(context),
      );
    } else if (_kIsWindows) {
      return DragToResizeArea(
        window: widget.window,
        enableResizeEdges: isFilling
            ? []
            : [
                nativeapi.ResizeEdge.topLeft,
                nativeapi.ResizeEdge.top,
                nativeapi.ResizeEdge.topRight,
              ],
        child: widget.child,
      );
    }

    return widget.child;
  }
}

// ignore: non_constant_identifier_names
TransitionBuilder VirtualWindowFrameInit() {
  return (_, Widget? child) {
    return VirtualWindowFrame(child: child!);
  };
}
