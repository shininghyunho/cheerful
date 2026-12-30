import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/day_part.dart';
import '../../../app/glass_card.dart';
import '../../../data/database/app_database.dart';
import '../../../data/database/enums.dart';
import '../../../notifications/cheer_scheduler.dart';
import '../settings_store.dart';
import 'style_picker.dart';

/// 24시간 시계에서 알림을 고르고, 추가하고, 바꾸고, 지운다. 바꾸면 바로 저장된다.
class CheerClock extends ConsumerStatefulWidget {
  const CheerClock({super.key});

  @override
  ConsumerState<CheerClock> createState() => _CheerClockState();
}

class _CheerClockState extends ConsumerState<CheerClock> {
  int? _selectedId;

  SettingsStore get _store => ref.read(settingsStoreProvider);

  void _select(int id) => setState(() => _selectedId = id);

  Future<void> _add(CheerStyle style) async {
    // 알림이 늘거나 시간이 바뀌면 지운 알림을 되돌릴 자리가 없을 수 있다.
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    final id = await _store.add(style);
    if (id != null && mounted) _select(id);
  }

  Future<void> _move(NotificationSetting alarm, int minutes) {
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    return _store.moveTime(alarm.id, minutes);
  }

  Future<void> _pickTime(NotificationSetting alarm) async {
    final messenger = ScaffoldMessenger.of(context)..removeCurrentSnackBar();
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
  }

  Future<void> _delete(NotificationSetting alarm) async {
    final messenger = ScaffoldMessenger.of(context)..removeCurrentSnackBar();
    final store = _store; // 다른 화면으로 옮긴 뒤에도 되돌릴 수 있다.
    final time = _timeOf(alarm).format(context);
    if (!await store.delete(alarm.id)) return;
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
            await store.restore(alarm);
            if (mounted) _select(alarm.id);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final alarms = ref.watch(notificationSettingsProvider);
    return switch (alarms) {
      AsyncValue(:final value?) => _clock(value),
      AsyncError() => const Text('알림 설정을 불러오지 못했습니다.'),
      _ => const SizedBox.shrink(),
    };
  }

  Widget _clock(List<NotificationSetting> alarms) {
    final selected = alarms.firstWhere(
      (a) => a.id == _selectedId,
      orElse: () => alarms.first,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
          child: Text(
            '+ 버튼으로 알림을 추가하세요.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        GlassCard(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Center(
            // 좁은 화면에서는 시계 전체를 줄인다.
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: _Dial(
                alarms: alarms,
                selected: selected,
                onSelect: _select,
                onAdd: alarms.length < maxAlarms
                    ? () => _add(selected.style)
                    : null,
              ),
            ),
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

/// 알림이 울리는 시각을 보여주는 24시간 시계. 0시가 위쪽이다.
class _Dial extends StatelessWidget {
  const _Dial({
    required this.alarms,
    required this.selected,
    required this.onSelect,
    required this.onAdd,
  });

  final List<NotificationSetting> alarms;
  final NotificationSetting selected;
  final ValueChanged<int> onSelect;
  final VoidCallback? onAdd;

  static const _size = Size(328, 328);
  static const _center = Offset(164, 150);
  static const _ringRadius = 84.0;
  static const _buttonRadius = 118.0;
  static const _buttonSize = 48.0;

  /// 버튼이 겹치지 않는 가장 작은 각도.
  static const _minGap = 27.0;

  static Offset _at(double degrees, double radius) =>
      _center + Offset.fromDirection((degrees - 90) * pi / 180, radius);

  static double _timeAngle(NotificationSetting alarm) => alarm.minuteOfDay / 4;

  /// 시간이 가까워 겹치는 버튼을 양쪽으로 조금씩 벌린 각도.
  static List<double> _spread(List<double> angles) {
    final result = [...angles];
    if (result.length < 2) return result;
    for (var round = 0; round < 300; round++) {
      for (var i = 0; i < result.length; i++) {
        final next = (i + 1) % result.length;
        final gap = result[next] - result[i] + (next == 0 ? 360 : 0);
        if (gap >= _minGap) continue;
        result[i] -= (_minGap - gap) / 2;
        result[next] += (_minGap - gap) / 2;
      }
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final hint = theme.textTheme.bodyMedium?.copyWith(
      color: colors.onSurfaceVariant,
    );
    final angles = _spread([for (final a in alarms) _timeAngle(a)]);

    // 크기가 정해진 그림이므로 글자를 키우지 않는다. 고른 알림의 시간은 아래
    // 카드에서 큰 글자로 볼 수 있다.
    return MediaQuery.withNoTextScaling(
      child: SizedBox.fromSize(
        size: _size,
        child: CustomPaint(
          painter: _DialPainter(
            hands: [
              for (final (i, alarm) in alarms.indexed)
                (
                  from: _at(_timeAngle(alarm), _ringRadius),
                  to: _at(angles[i], _buttonRadius),
                  color: alarm.style.color,
                ),
            ],
            tickColor: colors.onSurfaceVariant,
            ringColor: _fillColor(context),
          ),
          child: Stack(
            children: [
              for (final hour in const [0, 6, 12, 18])
                _centered(
                  _at(hour * 15, 57),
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
                _center,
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
              for (final (i, alarm) in alarms.indexed)
                _centered(
                  _at(angles[i], _buttonRadius),
                  const Size.square(_buttonSize),
                  _AlarmButton(
                    alarm: alarm,
                    selected: alarm.id == selected.id,
                    onTap: () => onSelect(alarm.id),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  static Widget _centered(Offset center, Size size, Widget child) =>
      Positioned.fromRect(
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
  });

  final NotificationSetting alarm;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final time = _timeOf(alarm).format(context);
    return Semantics(
      button: true,
      selected: selected,
      label: '$time ${alarm.style.label} 알림${alarm.enabled ? '' : ', 꺼짐'}',
      child: Opacity(
        opacity: alarm.enabled ? 1 : 0.5,
        child: Material(
          color: alarm.style.color,
          shape: CircleBorder(
            side: BorderSide(
              width: 4,
              color: selected
                  ? Theme.of(context).colorScheme.onSurface
                  : Colors.white,
            ),
          ),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: Icon(alarm.style.icon, size: 22, color: Colors.white),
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
  });

  final NotificationSetting alarm;
  final VoidCallback onEarlier;
  final VoidCallback onLater;
  final VoidCallback onPickTime;
  final ValueChanged<bool> onEnabled;
  final VoidCallback? onDelete;
  final ValueChanged<CheerStyle> onStyle;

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
        for (final row in [styles.sublist(0, 2), styles.sublist(2)])
          Row(
            spacing: 6,
            children: [
              for (final style in row)
                Expanded(
                  child: _StyleButton(
                    style: style,
                    selected: style == alarm.style,
                    onTap: () => onStyle(style),
                  ),
                ),
            ],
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
      child: TextButton.icon(
        onPressed: onTap,
        style: TextButton.styleFrom(
          alignment: Alignment.centerLeft,
          minimumSize: const Size(0, 44),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          backgroundColor: selected ? colors.primary : _fillColor(context),
          foregroundColor: selected ? colors.onPrimary : colors.onSurface,
        ),
        icon: Icon(style.icon, size: 18),
        label: Text(style.label),
      ),
    );
  }
}

/// 유리 카드 위에 놓인 버튼과 시계 테두리의 색.
Color _fillColor(BuildContext context) => Colors.white.withValues(
  alpha: Theme.of(context).brightness == Brightness.dark ? 0.12 : 0.6,
);
