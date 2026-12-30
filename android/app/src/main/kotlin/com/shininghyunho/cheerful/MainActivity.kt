package com.shininghyunho.cheerful

import android.app.PendingIntent
import android.content.Intent
import android.os.Build
import android.os.Handler
import android.os.Looper
import androidx.core.content.FileProvider
import com.dexterous.flutterlocalnotifications.FlutterLocalNotificationsPlugin
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMethodCodec
import java.io.File

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        scheduleInBackground(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        // 알람 수백 개를 확인하는 동안 화면이 끊기지 않도록 백그라운드 스레드에서 실행한다.
        MethodChannel(
            messenger,
            "cheerful/alarms",
            StandardMethodCodec.INSTANCE,
            messenger.makeBackgroundTaskQueue(),
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "registered" -> result.success(call.arguments<List<Int>>()!!.filter(::isRegistered))
                else -> result.notImplemented()
            }
        }
        MethodChannel(messenger, "cheerful/update")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    // 여기서 난 예외는 Flutter가 Dart 쪽 PlatformException으로 전달한다.
                    "install" -> {
                        openInstaller(File(call.arguments<String>()!!))
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        // 키보드가 닫히는 속도는 Android 11부터 바꿀 수 있다.
        val keyboard =
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) SlowKeyboard(window) else null
        MethodChannel(messenger, "cheerful/keyboard")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "hide" -> if (keyboard == null) result.success(true) else keyboard.hide(result)
                    "reopen" -> {
                        keyboard?.reopen()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    /**
     * flutter_local_notifications의 예약과 취소를 백그라운드 스레드에서 실행한다.
     *
     * 패키지는 알림 하나를 예약하거나 취소할 때마다 저장된 예약 목록 전체를 읽고 다시 쓴다.
     * 수백 개를 메인 스레드에서 처리하면 그동안 화면이 끊긴다. 권한 요청처럼 화면이 필요한
     * 나머지 기능은 그대로 메인 스레드에서 실행한다.
     */
    private fun scheduleInBackground(flutterEngine: FlutterEngine) {
        val plugin = flutterEngine.plugins.get(FlutterLocalNotificationsPlugin::class.java)
            as FlutterLocalNotificationsPlugin
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        val mainThread = Handler(Looper.getMainLooper())
        MethodChannel(
            messenger,
            "dexterous.com/flutter/local_notifications",
            StandardMethodCodec.INSTANCE,
            messenger.makeBackgroundTaskQueue(),
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "zonedSchedule", "cancel", "cancelAllPendingNotifications", "pendingNotificationRequests" ->
                    plugin.onMethodCall(call, result)
                else -> mainThread.post { plugin.onMethodCall(call, result) }
            }
        }
    }

    /** 시스템 설치 화면을 연다. 설치할지는 사용자가 그 화면에서 정한다. */
    private fun openInstaller(apk: File) {
        val uri = FileProvider.getUriForFile(this, "$packageName.fileprovider", apk)
        startActivity(
            Intent(Intent.ACTION_VIEW)
                .setDataAndType(uri, "application/vnd.android.package-archive")
                .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION),
        )
    }

    /**
     * flutter_local_notifications가 등록한 알람이 Android에 남아 있는지 확인한다.
     *
     * 앱을 강제 종료하면 Android가 알람과 PendingIntent를 함께 지운다.
     * 패키지가 알람을 만드는 방식이 바뀌면 항상 false가 되어, 모두 다시 등록하게 된다.
     */
    private fun isRegistered(id: Int): Boolean {
        val intent = Intent().setClassName(
            this,
            "com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver",
        )
        val flags = PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE
        return PendingIntent.getBroadcast(this, id, intent, flags) != null
    }
}
