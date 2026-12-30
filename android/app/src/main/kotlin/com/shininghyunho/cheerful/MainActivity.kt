package com.shininghyunho.cheerful

import android.app.PendingIntent
import android.content.Intent
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "cheerful/alarms")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "registered" -> result.success(call.arguments<List<Int>>()!!.filter(::isRegistered))
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "cheerful/update")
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
