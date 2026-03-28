package com.example.medimeet_app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

// ══════════════════════════════════════════════════════════════════════════
// BootReceiver
//
// Triggered when the device finishes booting.
// Relaunches the app's MainActivity in the background so Flutter can
// re-initialise NotificationService and reschedule any pending reminders.
//
// File location:
//   android/app/src/main/kotlin/com/example/medimeet_app/BootReceiver.kt
// ══════════════════════════════════════════════════════════════════════════
class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == Intent.ACTION_BOOT_COMPLETED ||
            intent.action == "android.intent.action.QUICKBOOT_POWERON"
        ) {
            // Launch the Flutter engine in background so Dart code can
            // reschedule notifications via NotificationService.
            val relaunch = Intent(context, MainActivity::class.java).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                putExtra("from_boot", true)
            }
            context.startActivity(relaunch)
        }
    }
}