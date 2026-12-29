package com.shininghyunho.cheerful

import android.app.PendingIntent
import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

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
