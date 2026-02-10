package com.example.mdm_flutter

import android.app.admin.DevicePolicyManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.drawable.BitmapDrawable
import android.graphics.drawable.Drawable
import android.media.AudioManager
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.os.BatteryManager
import android.os.Build
import android.util.Base64
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.example.mdm_flutter/mdm"
    private lateinit var devicePolicyManager: DevicePolicyManager
    private lateinit var adminComponentName: ComponentName
    private var mediaPlayer: MediaPlayer? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        devicePolicyManager = getSystemService(Context.DEVICE_POLICY_SERVICE) as DevicePolicyManager
        adminComponentName = ComponentName(this, MdmDeviceAdminReceiver::class.java)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "startKioskMode" -> {
                    val allowedPackages = call.argument<List<String>>("allowedPackages")
                    startKioskMode(allowedPackages ?: emptyList())
                    result.success(true)
                }
                "stopKioskMode" -> {
                    stopKioskMode()
                    result.success(true)
                }
                "isInKioskMode" -> {
                    result.success(isInKioskMode())
                }
                "lockDevice" -> {
                    lockDevice()
                    result.success(true)
                }
                "unlockDevice" -> {
                    unlockDevice()
                    result.success(true)
                }
                "isDeviceOwner" -> {
                    result.success(devicePolicyManager.isDeviceOwnerApp(packageName))
                }
                "ringDevice" -> {
                    ringDevice()
                    result.success(true)
                }
                "stopRinging" -> {
                    stopRinging()
                    result.success(true)
                }
                "getBatteryLevel" -> {
                    result.success(getBatteryLevel())
                }
                "disableStatusBar" -> {
                    disableStatusBar()
                    result.success(true)
                }
                "enableStatusBar" -> {
                    enableStatusBar()
                    result.success(true)
                }
                "getInstalledApps" -> {
                    result.success(getInstalledApps())
                }
                "launchApp" -> {
                    val pkg = call.argument<String>("packageName")
                    if (pkg != null) {
                        launchApp(pkg)
                        result.success(true)
                    } else {
                        result.error("INVALID", "Package name required", null)
                    }
                }
                "setAllowedApps" -> {
                    val packages = call.argument<List<String>>("packages")
                    if (packages != null) {
                        setAllowedApps(packages)
                        result.success(true)
                    } else {
                        result.error("INVALID", "Package list required", null)
                    }
                }
                "hideApp" -> {
                    val pkg = call.argument<String>("packageName")
                    if (pkg != null) {
                        hideApp(pkg)
                        result.success(true)
                    } else {
                        result.error("INVALID", "Package name required", null)
                    }
                }
                "unhideApp" -> {
                    val pkg = call.argument<String>("packageName")
                    if (pkg != null) {
                        unhideApp(pkg)
                        result.success(true)
                    } else {
                        result.error("INVALID", "Package name required", null)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun startKioskMode(allowedPackages: List<String>) {
        if (devicePolicyManager.isDeviceOwnerApp(packageName)) {
            // Build the list: our app + allowed apps
            val packages = mutableListOf(packageName)
            packages.addAll(allowedPackages)
            devicePolicyManager.setLockTaskPackages(adminComponentName, packages.toTypedArray())
            startLockTask()
            devicePolicyManager.setKeyguardDisabled(adminComponentName, true)
            devicePolicyManager.setStatusBarDisabled(adminComponentName, true)
        } else {
            try {
                startLockTask()
            } catch (e: Exception) {
                // Not device owner
            }
        }
    }

    private fun stopKioskMode() {
        try {
            stopLockTask()
        } catch (e: Exception) {
            // May already be stopped
        }
        if (devicePolicyManager.isDeviceOwnerApp(packageName)) {
            devicePolicyManager.setKeyguardDisabled(adminComponentName, false)
            devicePolicyManager.setStatusBarDisabled(adminComponentName, false)
        }
    }

    private fun isInKioskMode(): Boolean {
        val activityManager = getSystemService(Context.ACTIVITY_SERVICE) as android.app.ActivityManager
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            activityManager.lockTaskModeState != android.app.ActivityManager.LOCK_TASK_MODE_NONE
        } else {
            activityManager.isInLockTaskMode
        }
    }

    private fun lockDevice() {
        if (devicePolicyManager.isAdminActive(adminComponentName)) {
            devicePolicyManager.lockNow()
        }
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
    }

    private fun unlockDevice() {
        window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
    }

    private fun ringDevice() {
        try {
            val audioManager = getSystemService(Context.AUDIO_SERVICE) as AudioManager
            audioManager.setStreamVolume(
                AudioManager.STREAM_ALARM,
                audioManager.getStreamMaxVolume(AudioManager.STREAM_ALARM),
                0
            )
            stopRinging()
            val alarmUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
                ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_RINGTONE)
            mediaPlayer = MediaPlayer().apply {
                setDataSource(this@MainActivity, alarmUri)
                setAudioStreamType(AudioManager.STREAM_ALARM)
                isLooping = true
                prepare()
                start()
            }
        } catch (e: Exception) {
            // Fallback
        }
    }

    private fun stopRinging() {
        mediaPlayer?.let {
            if (it.isPlaying) it.stop()
            it.release()
        }
        mediaPlayer = null
    }

    private fun getBatteryLevel(): Int {
        val batteryManager = getSystemService(Context.BATTERY_SERVICE) as BatteryManager
        return batteryManager.getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY)
    }

    private fun disableStatusBar() {
        if (devicePolicyManager.isDeviceOwnerApp(packageName)) {
            devicePolicyManager.setStatusBarDisabled(adminComponentName, true)
        }
    }

    private fun enableStatusBar() {
        if (devicePolicyManager.isDeviceOwnerApp(packageName)) {
            devicePolicyManager.setStatusBarDisabled(adminComponentName, false)
        }
    }

    // ── App Management ──

    private fun getInstalledApps(): List<Map<String, Any>> {
        val pm = packageManager
        val apps = mutableListOf<Map<String, Any>>()
        val intent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
        val resolveInfos = pm.queryIntentActivities(intent, 0)

        for (info in resolveInfos) {
            val pkg = info.activityInfo.packageName
            // Skip our own app
            if (pkg == packageName) continue

            try {
                val appInfo = pm.getApplicationInfo(pkg, 0)
                val appName = pm.getApplicationLabel(appInfo).toString()
                val icon = pm.getApplicationIcon(appInfo)
                val iconBase64 = drawableToBase64(icon)

                apps.add(mapOf(
                    "packageName" to pkg,
                    "appName" to appName,
                    "icon" to iconBase64
                ))
            } catch (e: Exception) {
                // Skip apps we can't get info for
            }
        }

        apps.sortBy { it["appName"] as String }
        return apps
    }

    private fun drawableToBase64(drawable: Drawable): String {
        val bitmap = if (drawable is BitmapDrawable) {
            drawable.bitmap
        } else {
            val bmp = Bitmap.createBitmap(
                drawable.intrinsicWidth.coerceAtLeast(1),
                drawable.intrinsicHeight.coerceAtLeast(1),
                Bitmap.Config.ARGB_8888
            )
            val canvas = Canvas(bmp)
            drawable.setBounds(0, 0, canvas.width, canvas.height)
            drawable.draw(canvas)
            bmp
        }
        val stream = ByteArrayOutputStream()
        bitmap.compress(Bitmap.CompressFormat.PNG, 80, stream)
        return Base64.encodeToString(stream.toByteArray(), Base64.NO_WRAP)
    }

    private fun launchApp(packageName: String) {
        val intent = this.packageManager.getLaunchIntentForPackage(packageName)
        if (intent != null) {
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            startActivity(intent)
        }
    }

    private fun setAllowedApps(packages: List<String>) {
        if (devicePolicyManager.isDeviceOwnerApp(this.packageName)) {
            val allPackages = mutableListOf(this.packageName)
            allPackages.addAll(packages)
            devicePolicyManager.setLockTaskPackages(adminComponentName, allPackages.toTypedArray())
        }
    }

    private fun hideApp(pkg: String) {
        if (devicePolicyManager.isDeviceOwnerApp(packageName)) {
            devicePolicyManager.setApplicationHidden(adminComponentName, pkg, true)
        }
    }

    private fun unhideApp(pkg: String) {
        if (devicePolicyManager.isDeviceOwnerApp(packageName)) {
            devicePolicyManager.setApplicationHidden(adminComponentName, pkg, false)
        }
    }

    override fun onDestroy() {
        stopRinging()
        super.onDestroy()
    }
}
