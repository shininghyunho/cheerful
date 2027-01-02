import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/day_part.dart';
import '../../app/glass_card.dart';
import '../../app/scene_scaffold.dart';
import '../../data/database/app_database.dart';
import 'settings_store.dart';
import 'widgets/cheer_clock.dart';

/// 문구 창이 이미 열려 있는지. 빠르게 두 번 눌러도 겹쳐 열리지 않게 한다.
bool _phraseSheetOpen = false;

/// 문구를 쓰는 창을 아래에서 올린다. [alarm]이 있으면 그 문구를 고친다.
Future<void> showPhraseSheet(
  BuildContext context, [
  NotificationSetting? alarm,
]) async {
  if (_phraseSheetOpen) return;
  _phraseSheetOpen = true;
  try {
    // 창이 열려 있는 동안에는 삭제 안내의 되돌리기를 누를 수 없다.
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    await showModalBottomSheet(
      context: context,
      useRootNavigator: true, // 아래쪽 탭도 가린다.
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _PhraseSheet(alarm),
    );
  } finally {
    _phraseSheetOpen = false;
  }
}

class _PhraseSheet extends ConsumerStatefulWidget {
  const _PhraseSheet(this.alarm);

  final NotificationSetting? alarm;

  @override
  ConsumerState<_PhraseSheet> createState() => _PhraseSheetState();
}

class _PhraseSheetState extends ConsumerState<_PhraseSheet> {
  late final _text = TextEditingController(text: widget.alarm?.phrase);
  late int _minute = widget.alarm?.minuteOfDay ?? suggestMinute(_alarms);
  String? _error;

  /// 저장·삭제·닫기가 진행 중인지. 빠르게 두 번 눌러도 한 번만 실행한다.
  bool _busy = false;

  /// 시간 선택창이 열려 있는지.
  bool _pickingTime = false;

  List<NotificationSetting> get _alarms =>
      ref.read(notificationSettingsProvider).value ?? const [];

  @override
  void dispose() {
    // 화면 이동 등으로 창이 그냥 사라져도 다음에 다시 열 수 있게 한다.
    _phraseSheetOpen = false;
    _text.dispose();
    super.dispose();
  }

  TimeOfDay get _time => TimeOfDay(hour: _minute ~/ 60, minute: _minute % 60);

  void _setMinute(int minute) => setState(() {
    _minute = minute;
    _error = null;
  });

  void _move(int step) => _setMinute(
    nextFreeMinute(_minute, step, {
      for (final a in _alarms)
        if (a.id != widget.alarm?.id) a.minuteOfDay,
    }),
  );

  Future<void> _pickTime() async {
    if (_pickingTime || _busy) return;
    setState(() => _pickingTime = true);
    try {
      final picked = await showTimePicker(
        context: context,
        initialTime: _time,
        helpText: '알림 시간',
      );
      if (picked != null && mounted) {
        _setMinute(picked.hour * 60 + picked.minute);
      }
    } finally {
      if (mounted) setState(() => _pickingTime = false);
    }
  }

  Future<void> _save() async {
    if (_busy) return;
    setState(() => _busy = true);
    var saved = false;
    try {
      saved = await ref
          .read(settingsStoreProvider)
          .savePhrase(
            id: widget.alarm?.id,
            phrase: _text.text.trim(),
            minuteOfDay: _minute,
          );
      if (!mounted) return;
      if (saved) {
        Navigator.pop(context);
      } else {
        setState(() => _error = '그 시간에는 이미 알림이 있어요');
      }
    } finally {
      // 저장에 성공하면 창이 닫히는 중에도 다시 누를 수 없게 그대로 둔다.
      if (!saved && mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete(NotificationSetting alarm) async {
    if (_busy) return;
    setState(() => _busy = true);
    final navigator = Navigator.of(context);
    await deleteAlarm(context, ref.read(settingsStoreProvider), alarm);
    navigator.pop();
  }

  void _close() {
    if (_busy) return;
    _busy = true;
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final alarm = widget.alarm;
    final step = IconButton.styleFrom(
      fixedSize: const Size.square(52),
      backgroundColor: colors.inversePrimary,
      foregroundColor: colors.onSurface,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: skyColors(ref.watch(dayPartProvider)).sublist(0, 2),
        ),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Material(
        type: MaterialType.transparency,
        // 키보드가 올라오면 그 위로 올라간다.
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 10,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          alarm == null ? '새 문구' : '문구 수정',
                          style: theme.textTheme.titleLarge,
                        ),
                      ),
                      IconButton(
                        tooltip: '닫기',
                        onPressed: _busy ? null : _close,
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                  GlassCard(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 10,
                      children: [
                        TextField(
                          controller: _text,
                          autofocus: alarm == null,
                          maxLength: maxPhraseLength,
                          minLines: 2,
                          maxLines: 3,
                          keyboardType: TextInputType.text,
                          textInputAction: TextInputAction.done,
                          decoration: InputDecoration(
                            hintText: '받고 싶은 말을 써보세요',
                            filled: true,
                            fillColor: Colors.white.withValues(
                              alpha: theme.brightness == Brightness.dark
                                  ? 0.14
                                  : 0.9,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                          ),
                          buildCounter: (
                            context, {
                            required currentLength,
                            required isFocused,
                            required maxLength,
                          }) => Text('$currentLength / $maxLength자'),
                        ),
                        Text('언제 받을까요?', style: theme.textTheme.titleMedium),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            IconButton(
                              tooltip: '30분 앞으로',
                              style: step,
                              onPressed: () => _move(-30),
                              icon: const Icon(Icons.remove),
                            ),
                            TextButton(
                              onPressed: _pickingTime || _busy
                                  ? null
                                  : _pickTime,
                              child: Text(
                                _time.format(context),
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: '30분 뒤로',
                              style: step,
                              onPressed: () => _move(30),
                              icon: const Icon(Icons.add),
                            ),
                          ],
                        ),
                        if (_error case final error?)
                          Text(
                            error,
                            textAlign: TextAlign.center,
                            style: TextStyle(color: colors.error),
                          ),
                      ],
                    ),
                  ),
                  ValueListenableBuilder(
                    valueListenable: _text,
                    builder: (context, value, _) => FilledButton(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                      ),
                      onPressed: value.text.trim().isEmpty || _busy
                          ? null
                          : _save,
                      child: const Text('저장'),
                    ),
                  ),
                  // 알림은 하나 이상 있어야 하므로 마지막 하나는 지울 수 없다.
                  if (alarm != null && _alarms.length > 1)
                    FilledButton(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                        backgroundColor: colors.error.withValues(alpha: 0.2),
                        foregroundColor: colors.onErrorContainer,
                      ),
                      onPressed: _busy ? null : () => _delete(alarm),
                      child: const Text('이 문구 삭제'),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
