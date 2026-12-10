package com.keyzavia.app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import androidx.work.Constraints
import androidx.work.Data
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.NetworkType
import androidx.work.PeriodicWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.Worker
import androidx.work.WorkerParameters
import org.json.JSONArray
import org.json.JSONObject
import java.io.IOException
import java.net.HttpURLConnection
import java.net.URL
import java.net.URLEncoder
import java.util.Locale
import java.util.concurrent.TimeUnit

/**
 * Looks now and then for news published in the back-office, and shows the newest one the user has
 * not seen as a notification (ADR-056). Reads only the public list, with the public key: no
 * session, no identifier. Lives in the app, never in the keyboard (H15).
 */
class NewsWorker(context: Context, params: WorkerParameters) : Worker(context, params) {
    override fun doWork(): Result {
        val server = inputData.getString(SERVER) ?: return Result.success()
        val key = inputData.getString(KEY) ?: return Result.success()
        val state = applicationContext.getSharedPreferences(STATE, Context.MODE_PRIVATE)
        val audiences = if (inputData.getBoolean(PLUS, false)) "all,plus" else "all,free"
        // Newer than what the user saw in the app and than the last one shown here.
        val after = listOfNotNull(inputData.getString(SINCE), state.getString(SHOWN, null))
            .joinToString("") { "&published_at=gt.${URLEncoder.encode(it, "UTF-8")}" }
        val query = "select=title,body,link,published_at&audience=in.($audiences)$after&order=published_at.desc&limit=1"
        return try {
            val connection = URL("$server/rest/v1/notifications?$query").openConnection() as HttpURLConnection
            connection.connectTimeout = TIMEOUT
            connection.readTimeout = TIMEOUT
            connection.setRequestProperty("apikey", key)
            if (connection.responseCode != HttpURLConnection.HTTP_OK) return Result.retry()
            val items = JSONArray(connection.inputStream.bufferedReader().use { it.readText() })
            if (items.length() > 0) {
                val item = items.getJSONObject(0)
                show(item)
                state.edit().putString(SHOWN, item.getString("published_at")).apply()
            }
            Result.success()
        } catch (_: IOException) {
            Result.retry()
        } catch (_: Exception) {
            Result.success() // An unreadable answer: the next check tries again.
        }
    }

    private fun show(item: JSONObject) {
        val context = applicationContext
        val manager = context.getSystemService(NotificationManager::class.java)
        if (!manager.areNotificationsEnabled()) return
        val language = Locale.getDefault().language
        fun text(field: String) = item.getJSONObject(field).let { it.optString(language).ifEmpty { it.getString("en") } }
        // A screen of the app, opened like the keyboard's links (Flutter reads the path as its route).
        val link = item.optString("link").takeIf { it.startsWith("/") } ?: "/inbox"
        val open = context.packageManager.getLaunchIntentForPackage(context.packageName)!!.apply {
            data = Uri.parse("keyzavia://app$link")
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        }
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            manager.createNotificationChannel(
                NotificationChannel(CHANNEL, context.getString(R.string.news_channel), NotificationManager.IMPORTANCE_DEFAULT),
            )
            Notification.Builder(context, CHANNEL)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(context)
        }
        val body = text("body")
        val notification = builder
            .setSmallIcon(R.drawable.ic_stat_news)
            .setContentTitle(text("title"))
            .setContentText(body)
            .setStyle(Notification.BigTextStyle().bigText(body))
            .setAutoCancel(true)
            .setContentIntent(PendingIntent.getActivity(context, 0, open, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT))
            .build()
        manager.notify(NOTIFICATION, notification)
    }

    companion object {
        private const val WORK = "news"
        private const val STATE = "news"
        private const val CHANNEL = "news"
        private const val NOTIFICATION = 1
        private const val TIMEOUT = 15_000
        private const val SERVER = "server"
        private const val KEY = "key"
        private const val PLUS = "plus"
        private const val SINCE = "since"
        private const val SHOWN = "shown"

        /** Every [hours] hours with a network; replaces the previous schedule and its inputs. */
        fun schedule(context: Context, server: String, key: String, hours: Long, plus: Boolean, since: String) {
            val request = PeriodicWorkRequestBuilder<NewsWorker>(hours.coerceAtLeast(1), TimeUnit.HOURS)
                .setConstraints(Constraints.Builder().setRequiredNetworkType(NetworkType.CONNECTED).build())
                .setInputData(
                    Data.Builder()
                        .putString(SERVER, server)
                        .putString(KEY, key)
                        .putBoolean(PLUS, plus)
                        .putString(SINCE, since)
                        .build(),
                )
                .build()
            WorkManager.getInstance(context).enqueueUniquePeriodicWork(WORK, ExistingPeriodicWorkPolicy.UPDATE, request)
        }

        fun cancel(context: Context) {
            WorkManager.getInstance(context).cancelUniqueWork(WORK)
        }
    }
}
