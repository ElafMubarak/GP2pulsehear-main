package com.example.pulse_hear

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.Intent
import android.os.IBinder
import androidx.core.app.NotificationCompat

/**
 * Minimal foreground service that keeps the Android process—and therefore the
 * Flutter/Dart isolate—alive while the app is in the background.
 *
 * Without this service, Android pauses the Dart isolate when the app is
 * backgrounded, which silently drops all BLE notify callbacks from the
 * XIAO wristband (baby_crying, fire_alarm, audio chunks, etc.).
 *
 * The service is started when BLE connects and stopped on disconnect.
 */
class BleBackgroundService : Service() {

    companion object {
        const val CHANNEL_ID  = "pulse_hear_ble"
        const val NOTIF_ID    = 1001
    }

    override fun onCreate() {
        super.onCreate()
        createChannel()
        startForeground(NOTIF_ID, buildNotification())
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int =
        START_STICKY

    override fun onBind(intent: Intent?): IBinder? = null

    private fun buildNotification(): Notification =
        NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle("PulseHear")
            .setContentText("Listening for wristband alerts…")
            .setSmallIcon(android.R.drawable.stat_sys_data_bluetooth)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setOngoing(true)
            .build()

    private fun createChannel() {
        val mgr = getSystemService(NotificationManager::class.java)
        if (mgr.getNotificationChannel(CHANNEL_ID) == null) {
            mgr.createNotificationChannel(
                NotificationChannel(
                    CHANNEL_ID,
                    "BLE background connection",
                    NotificationManager.IMPORTANCE_LOW
                ).apply { setShowBadge(false) }
            )
        }
    }
}
