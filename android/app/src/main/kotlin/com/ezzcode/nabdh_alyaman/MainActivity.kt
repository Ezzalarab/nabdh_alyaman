package com.ezzcode.nabdh_alyaman

import android.app.NotificationChannel
import android.app.NotificationManager
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        createNotificationChannels()
    }

    // The ids are the ones the server puts in each push (PushChannel).
    // Creating an existing channel changes nothing the user has set.
    private fun createNotificationChannels() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = getSystemService(NotificationManager::class.java)
        val high = NotificationManager.IMPORTANCE_HIGH
        val normal = NotificationManager.IMPORTANCE_DEFAULT
        val low = NotificationManager.IMPORTANCE_LOW
        // Quiet hours are gone: this channel is no longer used.
        manager.deleteNotificationChannel("sos_silent")
        manager.createNotificationChannels(
            listOf(
                NotificationChannel("sos_critical", "طلب دم عاجل", high).apply {
                    enableVibration(true)
                    vibrationPattern = longArrayOf(0, 500, 250, 500, 250, 500)
                },
                NotificationChannel("sos_urgent", "طلب دم عاجل (قديم)", high),
                NotificationChannel("sos", "تعويض دم", normal),
                NotificationChannel("system", "إشعارات التطبيق (صامتة)", low),
                NotificationChannel("system_sound", "إشعارات التطبيق", normal),
            )
        )
    }
}
