import 'package:flutter/services.dart';

const _channel = MethodChannel('cheerful/keyboard');

/// 키보드를 0.6초 동안 내린다. 도중에 [reopenKeyboard]로 되돌렸으면 false.
///
/// Android 10 이하에서는 속도를 바꿀 수 없어 키보드를 그대로 둔 채 바로 true를 돌려준다.
/// 포커스를 풀면 시스템 속도로 닫힌다.
Future<bool> hideKeyboardSlowly() async =>
    (await _channel.invokeMethod<bool>('hide'))!;

/// 내려가던 키보드를 다시 올린다.
Future<void> reopenKeyboard() => _channel.invokeMethod('reopen');
