import 'package:flutter_test/flutter_test.dart';
import 'package:window_manager/window_manager.dart';

// Exhaustive switch over the sealed `WindowEvent` hierarchy using only symbols
// exported by `package:window_manager/window_manager.dart`. Any newly added
// `WindowEvent` subclass in `nativeapi` that is missing from the export list
// will fail analysis here.
String _describeWindowEvent(WindowEvent event) => switch (event) {
  WindowFocusedEvent() => 'focused',
  WindowBlurredEvent() => 'blurred',
  WindowMinimizedEvent() => 'minimized',
  WindowMaximizedEvent() => 'maximized',
  WindowRestoredEvent() => 'restored',
  WindowMovedEvent() => 'moved',
  WindowResizedEvent() => 'resized',
  WindowCreatedEvent() => 'created',
  WindowClosedEvent() => 'closed',
  WindowEnteredFullScreenEvent() => 'entered_full_screen',
  WindowExitedFullScreenEvent() => 'exited_full_screen',
  WindowCloseRequestedEvent() => 'close_requested',
  WindowPropertyChangedEvent() => 'property_changed',
  WindowOcclusionChangedEvent() => 'occlusion_changed',
  WindowDockedEvent() => 'docked',
  WindowUndockedEvent() => 'undocked',
  WindowScaleFactorChangedEvent() => 'scale_factor_changed',
};

void main() {
  test('WindowEvent exports allow exhaustive switch', () {
    expect(_describeWindowEvent, isNotNull);
  });
}
