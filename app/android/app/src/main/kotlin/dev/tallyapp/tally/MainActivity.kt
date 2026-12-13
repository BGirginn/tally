package dev.tallyapp.tally

import android.app.ActivityManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.os.Build
import android.os.Bundle
import androidx.core.view.WindowCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        WindowCompat.setDecorFitsSystemWindows(window, false)
        super.onCreate(savedInstanceState)
    }

    private fun isLowRamDevice(): Boolean {
        val manager = getSystemService(ActivityManager::class.java) ?: return false
        if (manager.isLowRamDevice) return true
        val memInfo = ActivityManager.MemoryInfo()
        manager.getMemoryInfo(memInfo)
        return memInfo.totalMem in 1L..3_500_000_000L
    }

    private fun updateTimer(started: Long?) {
        val manager = getSystemService(NotificationManager::class.java)
        if (started == null) {
            manager.cancel("timer", 1)
            return
        }
        if (!manager.areNotificationsEnabled()) return
        val builder = if (Build.VERSION.SDK_INT >= 26) {
            manager.createNotificationChannel(
                NotificationChannel("timer", "Tally", NotificationManager.IMPORTANCE_LOW)
            )
            Notification.Builder(this, "timer")
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        val open = PendingIntent.getActivity(this, 0, packageManager.getLaunchIntentForPackage(packageName) ?: return,
            PendingIntent.FLAG_IMMUTABLE)
        manager.notify("timer", 1, builder.setContentTitle("Tally")
            .setSmallIcon(R.mipmap.ic_launcher).setOngoing(true)
            .setOnlyAlertOnce(true).setContentIntent(open)
            .setVisibility(Notification.VISIBILITY_PRIVATE)
            .setWhen(started).setUsesChronometer(true).build())
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "dev.tallyapp.tally/timer")
            .setMethodCallHandler { call, result ->
                if (call.method != "sync") {
                    result.notImplemented()
                } else {
                    updateTimer((call.arguments as? Number)?.toLong())
                    result.success(null)
                }
            }
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "dev.tallyapp.tally/account_storage",
        ).setMethodCallHandler { call, result ->
            if (call.method == "prepareDirectory") {
                result.success(File(noBackupFilesDir, "tally-accounts").absolutePath)
            } else {
                result.notImplemented()
            }
        }
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "dev.tallyapp.tally/device_capabilities",
        ).setMethodCallHandler { call, result ->
            if (call.method == "isLowRamDevice") {
                result.success(isLowRamDevice())
            } else {
                result.notImplemented()
            }
        }
    }
}
