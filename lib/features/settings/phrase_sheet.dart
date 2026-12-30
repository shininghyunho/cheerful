import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/day_part.dart';
import '../../app/glass_card.dart';
import '../../app/scene_scaffold.dart';
import '../../data/database/app_database.dart';
import 'settings_store.dart';
import 'widgets/cheer_clock.dart';

/// 문구를 쓰는 창을 아래에서 올린다. [alarm]이 있으면 그 문구를 고친다.
Future<void> showPhraseSheet(
  BuildContext context, [
  NotificationSetting? alarm,
]) {
  // 창이 열려 있는 동안에는 삭제 안내의 되돌리기를 누를 수 없다.
  ScaffoldMessenger.of(context).removeCurrentSnackBar();
  return showModalBottomSheet(
    context: context,
    useRootNavigator: true, // 아래쪽 탭도 가린다.
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => _PhraseSheet(alarm),
  );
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

  List<NotificationSetting> get _alarms =>
      ref.read(notificationSettingsProvider).value ?? const [];

  @override
  void dispose() {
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
    final picked = await showTimePicker(
      context: context,
      initialTime: _time,
      helpText: '알림 시간',
    );
    if (picked != null) _setMinute(picked.hour * 60 + picked.minute);
  }

  Future<void> _save() async {
    final saved = await ref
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
  }

  Future<void> _delete(NotificationSetting alarm) async {
    final navigator = Navigator.of(context);
    await deleteAlarm(context, ref.read(settingsStoreProvider), alarm);
    navigator.pop();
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
                        onPressed: () => Navigator.pop(context),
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
                              onPressed: _pickTime,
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
                      onPressed: value.text.trim().isEmpty ? null : _save,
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
                      onPressed: () => _delete(alarm),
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
