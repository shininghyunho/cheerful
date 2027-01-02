import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/day_part.dart';
import '../../../app/glass_card.dart';
import '../../../data/database/app_database.dart';
import '../../../data/database/enums.dart';
import '../../../notifications/cheer_scheduler.dart';
import '../../cheer/widgets/phrase_text.dart';
import '../phrase_sheet.dart';
import '../settings_store.dart';
import 'style_picker.dart';

/// 끌고 있는 알림. [angle]은 손가락을 따라가는 버튼의 각도이고, 손을 떼면 null이
/// 된다. [minute]은 손을 뗐을 때 저장할 시간이다.
typedef _Drag = ({int id, double? angle, int minute});

/// 지금 지우고 있는 알림 ID. 빠르게 두 번 눌러도 한 번만 지운다.
final _deleting = <int>{};

/// 알림을 지우고 되돌릴 수 있는 안내를 띄운다.
Future<void> deleteAlarm(
  BuildContext context,
  SettingsStore store, // 다른 화면으로 옮긴 뒤에도 되돌릴 수 있다.
  NotificationSetting alarm, {
  VoidCallback? onRestored,
}) async {
  if (!_deleting.add(alarm.id)) return;
  try {
    await _deleteAlarm(context, store, alarm, onRestored: onRestored);
  } finally {
    _deleting.remove(alarm.id);
  }
}

Future<void> _deleteAlarm(
  BuildContext context,
  SettingsStore store,
  NotificationSetting alarm, {
  VoidCallback? onRestored,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final time = _timeOf(alarm).format(context);
  if (!await store.delete(alarm.id)) return;
  // 삭제 안내가 쌓이지 않도록 마지막 것만 남긴다.
  messenger.removeCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      content: Text(
        '$time 알림을 삭제했어요',
        style: const TextStyle(color: Colors.white),
      ),
      behavior: SnackBarBehavior.floating,
      shape: const StadiumBorder(),
      backgroundColor: const Color(0xFF2B1A14),
      persist: false,
      action: SnackBarAction(
        label: '되돌리기',
        textColor: const Color(0xFFFFD9A0),
        onPressed: () async {
          if (await store.restore(alarm)) onRestored?.call();
        },
      ),
    ),
  );
}

/// 시계에 그리는 알림의 이름, 아이콘, 색. 직접 쓴 문구는 스타일 대신 '내 문구'다.
extension on NotificationSetting {
  String get label => phrase == null ? style.label : '내 문구';
  IconData get icon => phrase == null ? style.icon : Icons.edit_outlined;
  Color get color => phrase == null ? style.color : const Color(0xFF0F6E78);
}

/// 24시간 시계에서 알림을 고르고, 추가하고, 바꾸고, 지운다. 바꾸면 바로 저장된다.
class CheerClock extends ConsumerStatefulWidget {
  const CheerClock({super.key});

  @override
  ConsumerState<CheerClock> createState() => _CheerClockState();
}

class _CheerClockState extends ConsumerState<CheerClock> {
  int? _selectedId;

  /// 시간 선택창이 열려 있는지. 빠르게 두 번 눌러도 겹쳐 열리지 않게 한다.
  bool _pickingTime = false;

  /// 손을 뗀 뒤에도 저장한 시간이 목록에 반영될 때까지 남겨 둔다.
  _Drag? _drag;

  SettingsStore get _store => ref.read(settingsStoreProvider);

  /// 고르지 않으면 가장 이른 알림이 선택되어 보인다. 시간을 바꾸면 가장 이른
  /// 알림이 달라질 수 있으므로, 시간을 바꾸기 전에도 불러 선택을 고정한다.
  void _select(int id) => setState(() => _selectedId = id);

  Future<void> _add(CheerStyle style) async {
    // 알림이 늘거나 시간이 바뀌면 지운 알림을 되돌릴 자리가 없을 수 있다.
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    final id = await _store.add(style);
    if (id != null && mounted) _select(id);
  }

  Future<void> _move(NotificationSetting alarm, int minutes) {
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    _select(alarm.id);
    return _store.moveTime(alarm.id, minutes);
  }

  /// 시간은 10분 단위로 바뀐다. 다른 알림이 있는 시간이면 그 바로 앞에서 멈춘다.
  void _dragTo(
    List<NotificationSetting> alarms,
    NotificationSetting alarm,
    double angle,
  ) {
    final taken = {
      for (final a in alarms)
        if (a.id != alarm.id) a.minuteOfDay,
    };
    final back = _turn(_Dial._timeAngle(alarm), angle) > 0 ? -10 : 10;
    var minute = (angle * 4 / 10).round() * 10 % (24 * 60);
    while (taken.contains(minute)) {
      minute = (minute + back) % (24 * 60);
    }
    setState(() {
      _selectedId = alarm.id;
      _drag = (id: alarm.id, angle: angle, minute: minute);
    });
  }

  Future<void> _endDrag(int id) async {
    final drag = _drag;
    if (drag == null || drag.id != id) return;
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    final released = (id: id, angle: null, minute: drag.minute);
    setState(() => _drag = released);
    // 원래 시간에 놓으면 저장할 것이 없어 목록도 바뀌지 않는다.
    final changed = await _store.setTime(id, drag.minute);
    if (!changed && mounted && _drag == released) setState(() => _drag = null);
  }

  Future<void> _pickTime(NotificationSetting alarm) async {
    if (_pickingTime) return;
    _pickingTime = true;
    try {
      final messenger = ScaffoldMessenger.of(context)..removeCurrentSnackBar();
      _select(alarm.id);
      final time = _timeOf(alarm);
      final picked = await showTimePicker(
        context: context,
        initialTime: time,
        helpText: '알림 시간',
      );
      if (picked == null || picked == time) return;
      final changed = await _store.setTime(
        alarm.id,
        picked.hour * 60 + picked.minute,
      );
      if (!changed) {
        messenger.showSnackBar(
          const SnackBar(content: Text('그 시간에는 이미 알림이 있어요')),
        );
      }
    } finally {
      _pickingTime = false;
    }
  }

  Future<void> _delete(NotificationSetting alarm) => deleteAlarm(
    context,
    _store,
    alarm,
    onRestored: () {
      if (mounted) _select(alarm.id);
    },
  );

  @override
  Widget build(BuildContext context) {
    ref.listen(notificationSettingsProvider, (_, _) {
      if (_drag?.angle == null) _drag = null;
    });
    final alarms = ref.watch(notificationSettingsProvider);
    return switch (alarms) {
      AsyncValue(:final value?) => _clock(value),
      AsyncError() => const Text('알림 설정을 불러오지 못했습니다.'),
      _ => const SizedBox.shrink(),
    };
  }

  Widget _clock(List<NotificationSetting> saved) {
    final drag = _drag;
    final alarms = [
      for (final a in saved)
        a.id == drag?.id ? a.copyWith(minuteOfDay: drag!.minute) : a,
    ]..sort((a, b) => a.minuteOfDay.compareTo(b.minuteOfDay));
    final selected = alarms.firstWhere(
      (a) => a.id == _selectedId,
      orElse: () => alarms.first,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GlassCard(
          padding: const EdgeInsets.fromLTRB(0, 14, 0, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Text(
                  '아이콘을 끌어 시간을 바꾸고, + 버튼으로 추가하세요.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              // 좁은 화면에서는 시계 전체를 줄인다.
              Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: _Dial(
                    alarms: alarms,
                    selected: selected,
                    drag: drag,
                    onSelect: _select,
                    onDrag: (alarm, angle) => _dragTo(alarms, alarm, angle),
                    onDragEnd: _endDrag,
                    onAdd: alarms.length < maxAlarms
                        ? () => _add(selected.style)
                        : null,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        GlassCard(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
          child: _AlarmEditor(
            alarm: selected,
            onEarlier: () => _move(selected, -30),
            onLater: () => _move(selected, 30),
            onPickTime: () => _pickTime(selected),
            onEnabled: (enabled) => _store.setEnabled(selected.id, enabled),
            onDelete: alarms.length > 1 ? () => _delete(selected) : null,
            onStyle: (style) => _store.setStyle(selected.id, style),
            onEditPhrase: () => showPhraseSheet(context, selected),
          ),
        ),
      ],
    );
  }
}

TimeOfDay _timeOf(NotificationSetting alarm) =>
    TimeOfDay(hour: alarm.minuteOfDay ~/ 60, minute: alarm.minuteOfDay % 60);

String _partLabel(NotificationSetting alarm) =>
    switch (DayPart.at(DateTime(2000, 1, 1, alarm.minuteOfDay ~/ 60))) {
      DayPart.morning => '아침',
      DayPart.noon => '낮',
      DayPart.evening => '밤',
    };

/// 알림 하나를 시계에 그릴 각도. [time]은 실제 시각, [button]은 버튼의 위치다.
/// [held]면 끌고 있는 중이다.
typedef _Angles = ({double time, double button, bool held});

/// [from]에서 [to]까지 가까운 쪽으로 도는 각도. -180 이상 180 미만이다.
double _turn(double from, double to) => (to - from + 180) % 360 - 180;

/// 알림 ID별 각도를 부드럽게 바꾼다. 끌고 있는 알림은 바로 손가락을 따라간다.
class _AnglesTween extends Tween<Map<int, _Angles>> {
  _AnglesTween({required super.end});

  @override
  Map<int, _Angles> lerp(double t) => {
    for (final MapEntry(key: id, value: to) in end!.entries)
      id: switch (begin![id]) {
        final from? when !to.held => (
          time: from.time + _turn(from.time, to.time) * t,
          button: from.button + _turn(from.button, to.button) * t,
          held: false,
        ),
        _ => to,
      },
  };
}

/// 알림이 울리는 시각을 보여주는 24시간 시계. 0시가 위쪽이다.
class _Dial extends StatefulWidget {
  const _Dial({
    required this.alarms,
    required this.selected,
    required this.drag,
    required this.onSelect,
    required this.onDrag,
    required this.onDragEnd,
    required this.onAdd,
  });

  final List<NotificationSetting> alarms;
  final NotificationSetting selected;
  final _Drag? drag;
  final ValueChanged<int> onSelect;
  final void Function(NotificationSetting alarm, double angle) onDrag;
  final ValueChanged<int> onDragEnd;
  final VoidCallback? onAdd;

  static const _size = Size(328, 328);
  static const _center = Offset(164, 150);
  static const _ringRadius = 84.0;
  static const _buttonRadius = 118.0;
  static const _buttonSize = 48.0;
  static const _selectedButtonSize = 54.0;

  /// 버튼이 겹치지 않는 가장 작은 각도.
  static const _minGap = 27.0;

  static Offset _at(double degrees, double radius) =>
      _center + Offset.fromDirection((degrees - 90) * pi / 180, radius);

  static double _timeAngle(NotificationSetting alarm) => alarm.minuteOfDay / 4;

  /// 시간이 가까워 겹치는 버튼을 양쪽으로 조금씩 벌린 각도. [fixed]번째 버튼은
  /// 움직이지 않는다.
  static List<double> _spread(List<double> angles, int fixed) {
    final result = [...angles];
    if (result.length < 2) return result;
    for (var round = 0; round < 300; round++) {
      for (var i = 0; i < result.length; i++) {
        final next = (i + 1) % result.length;
        final gap = result[next] - result[i] + (next == 0 ? 360 : 0);
        if (gap >= _minGap) continue;
        final share = i == fixed
            ? 0.0
            : next == fixed
            ? 1.0
            : 0.5;
        result[i] -= (_minGap - gap) * share;
        result[next] += (_minGap - gap) * (1 - share);
      }
    }
    return result;
  }

  @override
  State<_Dial> createState() => _DialState();
}

class _DialState extends State<_Dial> {
  /// 버튼을 잡은 순간 버튼과 손가락의 각도 차이.
  double _grab = 0;

  double _fingerAngle(Offset globalPosition) {
    final box = context.findRenderObject()! as RenderBox;
    final offset = box.globalToLocal(globalPosition) - _Dial._center;
    return offset.direction * 180 / pi + 90;
  }

  Map<int, _Angles> _targets() {
    final alarms = widget.alarms;
    final held = widget.drag?.angle;
    final times = [
      for (final a in alarms)
        if (held != null && a.id == widget.drag!.id)
          // 자정 근처에서도 알림의 순서와 각도의 순서가 같게 한다.
          _Dial._timeAngle(a) + _turn(_Dial._timeAngle(a), held)
        else
          _Dial._timeAngle(a),
    ];
    final fixed = held == null
        ? -1
        : alarms.indexWhere((a) => a.id == widget.drag!.id);
    final buttons = _Dial._spread(times, fixed);
    return {
      for (final (i, a) in alarms.indexed)
        a.id: (time: times[i], button: buttons[i], held: i == fixed),
    };
  }

  @override
  Widget build(BuildContext context) {
    final targets = _targets();
    return TweenAnimationBuilder(
      tween: _AnglesTween(end: targets),
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      builder: (context, moving, _) => _face(context, {
        for (final MapEntry(key: id, value: target) in targets.entries)
          id: target.held ? target : moving[id] ?? target,
      }),
    );
  }

  Widget _face(BuildContext context, Map<int, _Angles> angles) {
    final _Dial(:alarms, :selected, :onAdd) = widget;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final hint = theme.textTheme.bodyMedium?.copyWith(
      color: colors.onSurfaceVariant,
    );

    // 크기가 정해진 그림이므로 글자를 키우지 않는다. 고른 알림의 시간은 아래
    // 카드에서 큰 글자로 볼 수 있다.
    return MediaQuery.withNoTextScaling(
      child: SizedBox.fromSize(
        size: _Dial._size,
        child: CustomPaint(
          painter: _DialPainter(
            hands: [
              for (final alarm in alarms)
                (
                  from: _Dial._at(angles[alarm.id]!.time, _Dial._ringRadius),
                  to: _Dial._at(angles[alarm.id]!.button, _Dial._buttonRadius),
                  color: alarm.color,
                ),
            ],
            tickColor: colors.onSurfaceVariant,
            ringColor: _fillColor(context),
          ),
          child: Stack(
            children: [
              for (final hour in const [0, 6, 12, 18])
                _centered(
                  _Dial._at(hour * 15, 57),
                  const Size(40, 20),
                  ExcludeSemantics(
                    child: Center(
                      child: Text(
                        '$hour시',
                        style: hint?.copyWith(fontSize: 12),
                      ),
                    ),
                  ),
                ),
              _centered(
                _Dial._center,
                const Size(72, 60),
                // 같은 내용을 아래 카드에서 읽어 준다.
                ExcludeSemantics(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      children: [
                        Text(_partLabel(selected), style: hint),
                        Text(
                          _timeOf(selected).format(context),
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 64,
                right: 64,
                bottom: 4,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    onAdd == null
                        ? '알림 ${alarms.length}개 · 더 추가할 수 없어요'
                        : '알림 ${alarms.length}개 · 최대 $maxAlarms개',
                    style: hint,
                  ),
                ),
              ),
              Positioned(
                left: 264,
                top: 257,
                child: Opacity(
                  opacity: onAdd == null ? 0.35 : 1,
                  child: IconButton(
                    tooltip: '알림 추가',
                    onPressed: onAdd,
                    icon: const Icon(Icons.add, size: 30),
                    style: IconButton.styleFrom(
                      fixedSize: const Size.square(64),
                      backgroundColor: const Color(0xFF6475FA),
                      disabledBackgroundColor: const Color(0xFF6475FA),
                      foregroundColor: colors.onPrimary,
                      disabledForegroundColor: colors.onPrimary,
                    ),
                  ),
                ),
              ),
              for (final alarm in alarms)
                _centered(
                  // 끄는 동안 순서가 바뀌어도 같은 버튼이 손가락을 따라가게 한다.
                  key: ValueKey(alarm.id),
                  _Dial._at(angles[alarm.id]!.button, _Dial._buttonRadius),
                  Size.square(
                    alarm.id == selected.id
                        ? _Dial._selectedButtonSize
                        : _Dial._buttonSize,
                  ),
                  _AlarmButton(
                    alarm: alarm,
                    selected: alarm.id == selected.id,
                    onTap: () => widget.onSelect(alarm.id),
                    onDragStart: (details) => _grab =
                        angles[alarm.id]!.button -
                        _fingerAngle(details.globalPosition),
                    onDragUpdate: (details) => widget.onDrag(
                      alarm,
                      (_fingerAngle(details.globalPosition) + _grab) % 360,
                    ),
                    onDragEnd: (_) => widget.onDragEnd(alarm.id),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  static Widget _centered(Offset center, Size size, Widget child, {Key? key}) =>
      Positioned.fromRect(
        key: key,
        rect: Rect.fromCenter(
          center: center,
          width: size.width,
          height: size.height,
        ),
        child: child,
      );
}

/// 시계의 테두리, 1시간마다 찍은 점, 실제 시각에서 버튼까지 이은 선을 그린다.
class _DialPainter extends CustomPainter {
  _DialPainter({
    required this.hands,
    required this.tickColor,
    required this.ringColor,
  });

  final List<({Offset from, Offset to, Color color})> hands;
  final Color tickColor;
  final Color ringColor;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawCircle(
      _Dial._center,
      _Dial._ringRadius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 16
        ..color = ringColor,
    );
    for (var hour = 0; hour < 24; hour++) {
      canvas.drawCircle(
        _Dial._at(hour * 15, _Dial._ringRadius),
        1,
        Paint()..color = tickColor,
      );
    }
    for (final (:from, :to, :color) in hands) {
      canvas
        ..drawLine(
          from,
          to,
          Paint()
            ..strokeWidth = 3
            ..color = color,
        )
        ..drawCircle(from, 6, Paint()..color = Colors.white)
        ..drawCircle(from, 4, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_DialPainter old) => true;
}

class _AlarmButton extends StatelessWidget {
  const _AlarmButton({
    required this.alarm,
    required this.selected,
    required this.onTap,
    required this.onDragStart,
    required this.onDragUpdate,
    required this.onDragEnd,
  });

  final NotificationSetting alarm;
  final bool selected;
  final VoidCallback onTap;
  final GestureDragStartCallback onDragStart;
  final GestureDragUpdateCallback onDragUpdate;
  final GestureDragEndCallback onDragEnd;

  @override
  Widget build(BuildContext context) {
    final time = _timeOf(alarm).format(context);
    return Semantics(
      button: true,
      selected: selected,
      label: '$time ${alarm.label} 알림${alarm.enabled ? '' : ', 꺼짐'}',
      child: Opacity(
        opacity: alarm.enabled ? 1 : 0.5,
        child: Material(
          type: MaterialType.transparency,
          // 가로와 세로를 따로 받아야 화면 스크롤보다 먼저 끌기로 인식된다.
          child: GestureDetector(
            excludeFromSemantics: true,
            dragStartBehavior: DragStartBehavior.down,
            onHorizontalDragStart: onDragStart,
            onHorizontalDragUpdate: onDragUpdate,
            onHorizontalDragEnd: onDragEnd,
            onVerticalDragStart: onDragStart,
            onVerticalDragUpdate: onDragUpdate,
            onVerticalDragEnd: onDragEnd,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onTap,
              // 고른 알림에만 강조색 고리를 두른다. 나머지는 고리 자리를 비워
              // 작게 보이지만 누를 수 있는 크기는 그대로다.
              child: Ink(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected
                      ? Theme.of(context).colorScheme.primary
                      : Colors.transparent,
                ),
                child: Ink(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: alarm.color,
                    border: Border.all(width: 3, color: Colors.white),
                  ),
                  child: Icon(
                    alarm.icon,
                    size: selected ? 24 : 18,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 고른 알림의 시간, 켜기/끄기, 스타일을 바꾸거나 알림을 지우는 부분.
class _AlarmEditor extends StatelessWidget {
  const _AlarmEditor({
    required this.alarm,
    required this.onEarlier,
    required this.onLater,
    required this.onPickTime,
    required this.onEnabled,
    required this.onDelete,
    required this.onStyle,
    required this.onEditPhrase,
  });

  final NotificationSetting alarm;
  final VoidCallback onEarlier;
  final VoidCallback onLater;
  final VoidCallback onPickTime;
  final ValueChanged<bool> onEnabled;
  final VoidCallback? onDelete;
  final ValueChanged<CheerStyle> onStyle;
  final VoidCallback onEditPhrase;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fill = IconButton.styleFrom(
      backgroundColor: _fillColor(context),
      foregroundColor: theme.colorScheme.onSurface,
    );
    const styles = CheerStyle.values;
    final time = [
      IconButton(
        tooltip: '30분 앞으로',
        style: fill,
        onPressed: onEarlier,
        icon: const Icon(Icons.remove),
      ),
      Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onPickTime,
          child: Semantics(
            button: true,
            hint: '시간 직접 고르기',
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                children: [
                  Text(
                    _partLabel(alarm),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    _timeOf(alarm).format(context),
                    key: const Key('alarm-time'),
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      IconButton(
        tooltip: '30분 뒤로',
        style: fill,
        onPressed: onLater,
        icon: const Icon(Icons.add),
      ),
    ];
    final actions = [
      Semantics(
        label: '알림 켜기',
        child: Switch(value: alarm.enabled, onChanged: onEnabled),
      ),
      IconButton(
        tooltip: '이 알림 삭제',
        onPressed: onDelete,
        icon: const Icon(Icons.delete_outline),
      ),
    ];
    // 글자가 크면 시간이 작게 줄어들지 않도록 두 줄로 나눈다.
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    return Column(
      spacing: 6,
      children: [
        if (largeText) ...[
          Row(children: time),
          Row(mainAxisAlignment: MainAxisAlignment.end, children: actions),
        ] else
          Row(children: [...time, const SizedBox(width: 6), ...actions]),
        if (alarm.phrase case final phrase?) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: PhraseText(
              phrase,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
          ),
          TextButton.icon(
            onPressed: onEditPhrase,
            style: TextButton.styleFrom(
              minimumSize: const Size.fromHeight(44),
              backgroundColor: _fillColor(context),
              foregroundColor: theme.colorScheme.onSurface,
            ),
            icon: const Icon(Icons.edit_outlined, size: 18),
            label: const Text('문구 수정'),
          ),
        ] else
          for (var start = 0; start < styles.length; start += 3)
            // 큰 글자에서 이름이 두 줄이 되어도 같은 줄의 버튼 높이를 맞춘다.
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 6,
                children: [
                  for (final style in styles.sublist(start, start + 3))
                    Expanded(
                      child: _StyleButton(
                        style: style,
                        selected: style == alarm.style,
                        onTap: () => onStyle(style),
                      ),
                    ),
                ],
              ),
            ),
      ],
    );
  }
}

class _StyleButton extends StatelessWidget {
  const _StyleButton({
    required this.style,
    required this.selected,
    required this.onTap,
  });

  final CheerStyle style;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      selected: selected,
      child: TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          minimumSize: const Size(0, 74),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          backgroundColor: selected ? colors.primary : _fillColor(context),
          foregroundColor: selected ? colors.onPrimary : colors.onSurface,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            // 시계의 알림 버튼과 같은 색을 쓴다.
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: style.color,
                border: Border.all(width: 2, color: Colors.white),
              ),
              child: Icon(style.icon, size: 18, color: Colors.white),
            ),
            Text(style.label, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

/// 유리 카드 위에 놓인 버튼과 시계 테두리의 색.
Color _fillColor(BuildContext context) => Colors.white.withValues(
  alpha: Theme.of(context).brightness == Brightness.dark ? 0.12 : 0.6,
);
