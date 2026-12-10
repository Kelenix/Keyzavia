package com.keyzavia.app

import android.Manifest
import android.app.Activity
import android.app.NotificationManager
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.provider.Settings
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * The news of the app on Android's side (lib/features/inbox/data/inbox_api.dart, ADR-056): the
 * background check, and the permission to show notifications, asked only when the user turns
 * them on.
 */
class NewsChannel(private val activity: Activity) : MethodChannel.MethodCallHandler {
    private var asking: MethodChannel.Result? = null

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "allow" -> allow(result)
            "schedule" -> {
                NewsWorker.schedule(
                    activity,
                    server = call.argument<String>("server")!!,
                    key = call.argument<String>("key")!!,
                    hours = call.argument<Int>("hours")!!.toLong(),
                    plus = call.argument<Boolean>("plus")!!,
                    since = call.argument<String>("since")!!,
                )
                result.success(null)
            }
            "cancel" -> {
                NewsWorker.cancel(activity)
                result.success(null)
            }
            "openSettings" -> {
                activity.startActivity(
                    Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).putExtra(Settings.EXTRA_APP_PACKAGE, activity.packageName),
                )
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    /** Android 13 and later ask the user once; before, notifications are allowed unless turned off. */
    private fun allow(result: MethodChannel.Result) {
        val granted = Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU ||
            activity.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED
        if (granted) return result.success(activity.getSystemService(NotificationManager::class.java).areNotificationsEnabled())
        asking = result
        activity.requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), REQUEST)
    }

    fun onPermissionResult(requestCode: Int, grantResults: IntArray) {
        if (requestCode != REQUEST) return
        asking?.success(grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED)
        asking = null
    }

    private companion object {
        const val REQUEST = 4201
    }
}
