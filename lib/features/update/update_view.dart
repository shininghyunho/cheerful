import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'update_controller.dart';

Future<void> showUpdateDialog(BuildContext context, String version) =>
    showDialog<void>(
      context: context,
      builder: (_) => _UpdateDialog(version: version),
    );

class _UpdateDialog extends ConsumerWidget {
  const _UpdateDialog({required this.version});

  final String version;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(updateControllerProvider);
    return AlertDialog(
      title: const Text('새 버전이 있어요'),
      content: Text(
        _statusText(state) ?? 'v$version(으)로 업데이트할 수 있어요. 기록과 설정은 그대로 남아요.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(state.busy ? '닫기' : '나중에'),
        ),
        const _UpdateButton(),
      ],
    );
  }
}

/// 설정 화면의 버전 표시와 업데이트 버튼.
class UpdateTile extends ConsumerWidget {
  const UpdateTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = _statusText(ref.watch(updateControllerProvider));
    return ListTile(
      title: Text('버전 ${ref.watch(appVersionProvider).value ?? ''}'),
      subtitle: status == null ? null : Text(status),
      trailing: _UpdateButton(
        style: FilledButton.styleFrom(
          // 보이는 높이는 32이고, 누를 수 있는 높이는 위아래 여백을 더해 48이다.
          minimumSize: const Size(0, 32),
          tapTargetSize: MaterialTapTargetSize.padded,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          textStyle: Theme.of(context).textTheme.labelMedium,
        ),
      ),
    );
  }
}

class _UpdateButton extends ConsumerWidget {
  const _UpdateButton({this.style});

  final ButtonStyle? style;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(updateControllerProvider);
    return FilledButton.tonal(
      style: style,
      onPressed: state.busy
          ? null
          : ref.read(updateControllerProvider.notifier).run,
      child: Text(switch (state.step) {
        UpdateStep.checking => '확인 중…',
        UpdateStep.downloading => '${state.percent}%',
        UpdateStep.ready => '설치',
        _ => '업데이트',
      }),
    );
  }
}

String? _statusText(UpdateState state) => switch (state.step) {
  UpdateStep.latest => '최신 버전이에요.',
  UpdateStep.downloading => '새 버전을 내려받고 있어요.',
  UpdateStep.ready => '내려받았어요. 설치 화면에서 설치를 눌러 주세요.',
  UpdateStep.failed => state.error,
  UpdateStep.idle || UpdateStep.checking => null,
};
