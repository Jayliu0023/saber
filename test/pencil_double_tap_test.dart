import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saber/components/toolbar/toolbar.dart';
import 'package:saber/data/file_manager/file_manager.dart';
import 'package:saber/data/flavor_config.dart';
import 'package:saber/data/prefs.dart';
import 'package:saber/data/tools/eraser.dart';
import 'package:saber/data/tools/highlighter.dart';
import 'package:saber/data/tools/pencil.dart';
import 'package:saber/pages/editor/editor.dart';

import 'utils/test_mock_channel_handlers.dart';

void main() {
  FlavorConfig.setup();
  FileManager.documentsDirectory =
      '$tmpDir/pencil_double_tap_test/${FileManager.appRootDirectoryPrefix}';
  final ios = TargetPlatformVariant.only(TargetPlatform.iOS);
  late MockStreamHandlerEventSink taps;
  late bool cancelled;

  Future<EditorState> openNote(WidgetTester tester) async {
    cancelled = false;
    tester.binding.defaultBinaryMessenger.setMockStreamHandler(
      const EventChannel('com.adilhanney.saber/pencil_double_tap'),
      MockStreamHandler.inline(
        onListen: (_, events) {
          taps = events;
        },
        onCancel: (_) {
          cancelled = true;
        },
      ),
    );
    stows.lastTool.value = .highlighter;
    await tester.pumpWidget(MaterialApp(home: Editor(path: '/pencil-test')));
    await tester.pump();
    return tester.state<EditorState>(find.byType(Editor));
  }

  testWidgets('Double tap restores the exact tool loaded with the note', (
    tester,
  ) async {
    final editor = await openNote(tester);
    final highlighter = editor.currentTool;
    expect(highlighter, isA<Highlighter>());
    taps.success('switchEraser');
    await tester.pump();
    expect(editor.currentTool, isA<Eraser>());
    expect(editor.stylusButtonWasPressed, isFalse);
    taps.success('switchEraser');
    await tester.pump();
    expect(editor.currentTool, same(highlighter));
    expect(stows.lastTool.value, highlighter.toolId);
    await tester.pumpWidget(const SizedBox.shrink());
    expect(cancelled, isTrue);
  }, variant: ios);

  testWidgets('Double tap alternates between the two most recent tools', (
    tester,
  ) async {
    final editor = await openNote(tester);
    final highlighter = editor.currentTool;
    final pencil = Pencil.currentPencil;
    tester.widget<Toolbar>(find.byType(Toolbar)).setTool(pencil);
    await tester.pump();
    taps.success('switchPrevious');
    await tester.pump();
    expect(editor.currentTool, same(highlighter));
    taps.success('switchPrevious');
    await tester.pump();
    expect(editor.currentTool, same(pencil));
  }, variant: ios);

  testWidgets('Double tap cannot interrupt a stroke or edit a read-only note', (
    tester,
  ) async {
    final editor = await openNote(tester);
    final tool = editor.currentTool;
    editor.dragPageIndex = 0;
    taps.success('switchEraser');
    await tester.pump();
    expect(editor.currentTool, same(tool));
    editor.dragPageIndex = null;
    editor.coreInfo.readOnlyReason = .versionTooNew;
    tester.element(find.byType(Editor)).markNeedsBuild();
    await tester.pump();
    taps.success('switchEraser');
    await tester.pump();
    expect(editor.currentTool, same(tool));
  }, variant: ios);

  testWidgets('A dialog blocks double taps until the editor is visible again', (
    tester,
  ) async {
    final editor = await openNote(tester);
    final tool = editor.currentTool;
    final dialog = showDialog<void>(
      context: editor.context,
      builder: (_) => const SizedBox.shrink(),
    );
    await tester.pumpAndSettle();
    taps.success('switchEraser');
    await tester.pump();
    expect(editor.currentTool, same(tool));

    Navigator.of(editor.context).pop();
    await tester.pumpAndSettle();
    await dialog;
    taps.success('switchPrevious');
    await tester.pump();
    expect(editor.currentTool, isA<Eraser>());
    taps.success('switchPrevious');
    await tester.pump();
    expect(editor.currentTool, same(tool));
  }, variant: ios);
}
