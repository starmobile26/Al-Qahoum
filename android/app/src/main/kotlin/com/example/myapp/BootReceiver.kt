package com.alqahoom.payment

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodChannel

class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context?, intent: Intent?) {
        if (intent?.action == Intent.ACTION_BOOT_COMPLETED) {
            // Use MethodChannel to call Dart side to reschedule notifications
            try {
                val engine = FlutterEngine(context!!)
                engine.dartExecutor.executeDartEntrypoint(DartExecutor.DartEntrypoint.createDefault())
                val channel = MethodChannel(engine.dartExecutor.binaryMessenger, "myapp/boot")
                channel.invokeMethod("onBoot", null)
            } catch (e: Exception) {
                // ignore
            }
        }
    }
}
