package com.example.mdm_flutter

import android.app.admin.DevicePolicyManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.media.AudioManager
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.os.PowerManager
import android.util.Log
import com.google.firebase.messaging.FirebaseMessagingService
import com.google.firebase.messaging.RemoteMessage
import org.json.JSONObject

class MdmFirebaseMessagingService : FirebaseMessagingService() {

    companion object {
        private const val TAG = "MdmFcmService"
        private var mediaPlayer: MediaPlayer? = null
    }

    override fun onMessageReceived(message: RemoteMessage) {
        super.onMessageReceived(message)
        Log.d(TAG, "Message received: ${message.data}")

        val data = message.data
        val command = data["command"] ?: return

        // Wake up the device to process the command
        val powerManager = applicationContext.getSystemService(Context.POWER_SERVICE) as PowerManager
        val wakeLock = powerManager.newWakeLock(
            PowerManager.PARTIAL_WAKE_LOCK,
            "mdm:command_wake_lock"
        )
        wakeLock.acquire(30_000) // 30 seconds max

        try {
            when (command) {
                "lock" -> handleLock()
                "unlock" -> handleUnlock()
                "ring" -> handleRing()
                "stopRing" -> handleStopRing()
                "message" -> bringAppToForeground()
                "locate" -> bringAppToForeground()
                "enableApp" -> handleEnableApp(data)
                "disableApp" -> handleDisableApp(data)
            }

            // Bring the app to foreground for lock/message/unlock commands
            if (command == "lock" || command == "message" || command == "unlock") {
                bringAppToForeground()
            }
        } finally {
            if (wakeLock.isHeld) {
                wakeLock.release()
            }
        }
    }

    private fun handleLock() {
        val dpm = applicationContext.getSystemService(Context.DEVICE_POLICY_SERVICE) as DevicePolicyManager
        val admin = ComponentName(applicationContext, MdmDeviceAdminReceiver::class.java)
        if (dpm.isAdminActive(admin)) {
            dpm.lockNow()
            Log.d(TAG, "Device locked via background service")
        }
    }

    private fun handleUnlock() {
        bringAppToForeground()
        Log.d(TAG, "Device unlock triggered via background service")
    }

    private fun handleRing() {
        try {
            handleStopRing()

            val audioManager = applicationContext.getSystemService(Context.AUDIO_SERVICE) as AudioManager
            audioManager.setStreamVolume(
                AudioManager.STREAM_ALARM,
                audioManager.getStreamMaxVolume(AudioManager.STREAM_ALARM),
                0
            )

            val alarmUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
                ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_RINGTONE)

            mediaPlayer = MediaPlayer().apply {
                setDataSource(applicationContext, alarmUri)
                @Suppress("DEPRECATION")
                setAudioStreamType(AudioManager.STREAM_ALARM)
                isLooping = true
                prepare()
                start()
            }
            Log.d(TAG, "Device ringing via background service")
        } catch (e: Exception) {
            Log.e(TAG, "Ring failed: ${e.message}")
        }
    }

    private fun handleStopRing() {
        mediaPlayer?.let {
            if (it.isPlaying) it.stop()
            it.release()
        }
        mediaPlayer = null
    }

    private fun handleEnableApp(data: Map<String, String>) {
        val pkg = extractPayloadField(data, "packageName") ?: return
        val dpm = applicationContext.getSystemService(Context.DEVICE_POLICY_SERVICE) as DevicePolicyManager
        val admin = ComponentName(applicationContext, MdmDeviceAdminReceiver::class.java)
        if (dpm.isDeviceOwnerApp(applicationContext.packageName)) {
            dpm.setApplicationHidden(admin, pkg, false)
            Log.d(TAG, "App enabled: $pkg")
        }
    }

    private fun handleDisableApp(data: Map<String, String>) {
        val pkg = extractPayloadField(data, "packageName") ?: return
        val dpm = applicationContext.getSystemService(Context.DEVICE_POLICY_SERVICE) as DevicePolicyManager
        val admin = ComponentName(applicationContext, MdmDeviceAdminReceiver::class.java)
        if (dpm.isDeviceOwnerApp(applicationContext.packageName)) {
            dpm.setApplicationHidden(admin, pkg, true)
            Log.d(TAG, "App disabled: $pkg")
        }
    }

    private fun extractPayloadField(data: Map<String, String>, field: String): String? {
        val payload = data["payload"] ?: return null
        return try {
            val json = JSONObject(payload)
            json.optString(field, null)
        } catch (e: Exception) {
            null
        }
    }

    private fun bringAppToForeground() {
        val intent = Intent(applicationContext, MainActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_REORDER_TO_FRONT)
        }
        applicationContext.startActivity(intent)
    }

    override fun onNewToken(token: String) {
        super.onNewToken(token)
        Log.d(TAG, "New FCM token: $token")
    }
}
