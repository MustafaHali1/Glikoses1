package com.glikoses.glikoses_app

import android.media.Ringtone
import android.media.RingtoneManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var aktifZil: Ringtone? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.glikoses/alarm_sesi")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "cal" -> {
                        val tip = call.argument<String>("tip") ?: "alarm"
                        aktifZil?.stop()
                        val uri = when (tip) {
                            "zil" -> RingtoneManager.getDefaultUri(RingtoneManager.TYPE_RINGTONE)
                            "bildirim" -> RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
                            else -> RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
                        }
                        aktifZil = RingtoneManager.getRingtone(applicationContext, uri)
                        aktifZil?.play()
                        result.success(true)
                    }
                    "sustur" -> {
                        aktifZil?.stop()
                        aktifZil = null
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
