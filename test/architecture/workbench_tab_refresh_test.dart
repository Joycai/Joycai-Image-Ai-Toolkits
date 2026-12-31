import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The real assistant starts database reads and filesystem timers on entry
/// (see workbench_shortcut_scope_test.dart). Pin the synchronous notification
/// order here without relying on when those asynchronous reads finish.
void main() {
  final screen = File('lib/screens/workbench/workbench_screen.dart').readAsStringSync();
  final state = File('lib/state/app_state.dart').readAsStringSync();

  String method(String source, String signature) {
    final start = source.indexOf(signature);
    expect(start, isNonNegative, reason: signature);
    final end = source.indexOf('\n  }', start);
    expect(end, greaterThan(start), reason: signature);
    return source.substring(start, end).replaceAll(RegExp(r'//[^\n]*'), '');
  }

  test('toolbar changes leave the previous tab visible to the AppState listener', () {
    final init = method(screen, 'void _initTabController()');
    expect(init, contains('_tabController.addListener('));
    final listener = init.substring(init.indexOf('_tabController.addListener('));
    expect(listener, contains('setWorkbenchTab(_tabController.index)'));
    expect(
      listener,
      isNot(contains(RegExp(r'_lastKnownTabIndex\s*='))),
      reason: 'Pre-marking the tab as seen bypasses the assistant knowledge-base refresh.',
    );
    expect(listener, isNot(contains('_refreshKbStatus()')), reason: 'Only one refresh per switch.');
  });

  test('external and toolbar changes refresh after synchronizing the controller', () {
    final setter = method(state, 'void setWorkbenchTab(int index)');
    expect(setter, contains('workbenchTabIndex ='));
    expect(setter.indexOf('notifyListeners()'), greaterThan(setter.indexOf('workbenchTabIndex =')));
    expect(screen, contains('addListener(_onAppStateChanged)'));

    final handler = method(screen, 'void _onAppStateChanged()');
    expect(handler, contains('workbenchTabIndex != _lastKnownTabIndex'));
    final update = handler.indexOf('_lastKnownTabIndex =');
    final sync = handler.indexOf('_tabController.index = targetIndex');
    expect(update, isNonNegative);
    expect(sync, greaterThan(update), reason: 'Prevent controller notification feedback.');
    // Refresh outside the index-change branch. A toolbar click has already
    // advanced the controller when AppState notifies its listeners.
    expect(
      handler.substring(sync),
      matches(
        RegExp(
          r'_tabController\.index = targetIndex;\s*}\s*'
          r'if \(_tabController\.index == WorkbenchTab\.assistant\)\s*_refreshKbStatus\(\);',
        ),
      ),
    );
  });
}
