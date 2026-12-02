package app.hazri

import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.os.PowerManager
import android.provider.Settings
import androidx.core.view.WindowCompat
import com.android.installreferrer.api.InstallReferrerClient
import com.android.installreferrer.api.InstallReferrerStateListener
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// AudioServiceActivity, so a notification or lock-screen tap reaches the
// running instance rather than starting a second one.
class MainActivity : AudioServiceActivity() {
    private val channel = "app.hazri/system"

    // 02-notifications DP7: Hazri's own reminders, and the tap that opened
    // the app from one, held until Dart asks for it.
    private var reminders: MethodChannel? = null
    private var launchTap: Map<String, Any?>? = null

    // 17-app-updates, 18-rate-app: Google Play's update and rating card.
    private var play: PlayCore? = null

    private fun tapOf(intent: Intent?): Map<String, Any?>? {
        if (intent?.action != Reminders.ACTION_TAP) return null
        intent.getIntExtra(Reminders.EXTRA_ID, 0).let { if (it != 0) Reminders.dismiss(this, it) }
        return mapOf(
            "payload" to intent.getStringExtra(Reminders.EXTRA_PAYLOAD),
            "action" to intent.getStringExtra(Reminders.EXTRA_ACTION),
        )
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        val tap = tapOf(intent) ?: return
        val open = reminders
        if (open != null) open.invokeMethod("tap", tap) else launchTap = tap
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        // Android 15+ enforces edge-to-edge; opting in on every version keeps
        // one layout path, and Flutter handles the insets per screen.
        WindowCompat.setDecorFitsSystemWindows(window, false)
        super.onCreate(savedInstanceState)
        tapOf(intent)?.let { launchTap = it }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            window.isNavigationBarContrastEnforced = false
        }
    }

    @Deprecated("Play's update flow still answers through onActivityResult")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (play?.onActivityResult(requestCode, resultCode) == true) return
        @Suppress("DEPRECATION")
        super.onActivityResult(requestCode, resultCode, data)
    }

    override fun onDestroy() {
        play?.dispose()
        super.onDestroy()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val playChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app.hazri/play")
        val core = PlayCore(this, playChannel).also { play = it }
        playChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "isFromPlay" -> result.success(core.isFromPlay())
                "checkUpdate" -> core.check(result)
                "startUpdate" -> core.start(result)
                "completeUpdate" -> core.complete(result)
                "requestReview" -> core.requestReview(result)
                else -> result.notImplemented()
            }
        }
        reminders = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app.hazri/reminders").apply {
            setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "schedule" -> {
                            val args = call.arguments as Map<*, *>
                            val json = org.json.JSONObject()
                            for ((k, v) in args) json.put(k as String, if (v is Number && k == "at") v.toLong() else v)
                            Reminders.schedule(this@MainActivity, json)
                            result.success(null)
                        }
                        "scheduleAll" -> {
                            val list = (call.argument<List<Map<*, *>>>("reminders") ?: emptyList()).map { m ->
                                val json = org.json.JSONObject()
                                for ((k, v) in m) json.put(k as String, if (v is Number && k == "at") v.toLong() else v)
                                json
                            }
                            Reminders.scheduleAll(this@MainActivity, list)
                            result.success(null)
                        }
                        "cancel" -> {
                            Reminders.cancel(this@MainActivity, (call.argument<Number>("id") ?: 0).toInt())
                            result.success(null)
                        }
                        "dismiss" -> {
                            Reminders.dismiss(this@MainActivity, (call.argument<Number>("id") ?: 0).toInt())
                            result.success(null)
                        }
                        "pending" -> result.success(Reminders.pending(this@MainActivity))
                        "takeLaunchTap" -> {
                            result.success(launchTap)
                            launchTap = null
                        }
                        else -> result.notImplemented()
                    }
                } catch (e: Exception) {
                    result.error("reminders", e.toString(), null)
                }
            }
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    // Once notifications are denied, Android will not ask
                    // again, so the only way back is the settings page.
                    "openNotificationSettings" -> {
                        val intent = Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                            .putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                        startActivity(intent)
                        result.success(true)
                    }
                    // Diagnostics (02-notifications DP4): whether Android's
                    // battery optimisation is off for Hazri.
                    "ignoringBatteryOptimizations" -> {
                        val pm = getSystemService(POWER_SERVICE) as PowerManager
                        result.success(pm.isIgnoringBatteryOptimizations(packageName))
                    }
                    // 02-notifications DP6: probe alarms set straight
                    // through Android, and what became of them.
                    "probeAlarm" -> {
                        val at = AlarmProbeReceiver.schedule(
                            this,
                            call.argument<String>("kind") ?: "exact",
                            call.argument<Int>("seconds") ?: 60,
                            call.argument<String>("title") ?: "Hazri",
                            call.argument<String>("body") ?: "",
                        )
                        result.success(at)
                    }
                    "probeResults" -> result.success(AlarmProbeReceiver.results(this))
                    // Keep reminders coming (owner, 2026-11-19): whether Android
                    // will leave Hazri alone when it goes unused for months
                    // ("Pause app activity if unused" off), or null before
                    // Android 11, which has no such setting.
                    "unusedAppExempt" -> result.success(
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) packageManager.isAutoRevokeWhitelisted else null,
                    )
                    // That setting's own page for Hazri; the app's page if
                    // the phone has no such screen.
                    "openUnusedAppSettings" -> {
                        val pkg = android.net.Uri.fromParts("package", packageName, null)
                        try {
                            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) throw IllegalStateException()
                            startActivity(Intent(Intent.ACTION_AUTO_REVOKE_PERMISSIONS, pkg))
                        } catch (_: Exception) {
                            startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, pkg))
                        }
                        result.success(true)
                    }
                    // Hazri's own app page, where a phone maker's battery
                    // options for it live (Vivo, Oppo, Xiaomi, Realme).
                    "openAppSettings" -> {
                        startActivity(
                            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
                                .setData(android.net.Uri.parse("package:$packageName")),
                        )
                        result.success(true)
                    }
                    // DP6: the system list where Hazri's battery
                    // optimisation is switched off. The list, not the one-tap
                    // request, which Play reserves for a few kinds of app.
                    "openBatterySettings" -> {
                        val intent = Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS)
                        try {
                            startActivity(intent)
                            result.success(true)
                        } catch (_: Exception) {
                            startActivity(
                                Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
                                    .setData(android.net.Uri.parse("package:$packageName")),
                            )
                            result.success(true)
                        }
                    }
                    // 01-accounts §12: a web page in the browser, for the
                    // account deletion page. False when no app can open it.
                    "openUrl" -> {
                        val intent = Intent(
                            Intent.ACTION_VIEW,
                            android.net.Uri.parse(call.argument<String>("url") ?: ""),
                        ).addCategory(Intent.CATEGORY_BROWSABLE)
                        try {
                            startActivity(intent)
                            result.success(true)
                        } catch (_: android.content.ActivityNotFoundException) {
                            result.success(false)
                        }
                    }
                    // 16-sharing VC14, 08-sangat IV4b: which WhatsApp is on
                    // the phone, or null, so its button shows only then.
                    "whatsAppPackage" -> result.success(
                        listOf("com.whatsapp", "com.whatsapp.w4b").firstOrNull { installed(it) },
                    )
                    // The same: text, and a card from the cache if given,
                    // handed straight to that app. False when it cannot be.
                    "shareToPackage" -> result.success(
                        shareToPackage(
                            call.argument<String>("package") ?: "",
                            call.argument<String>("text") ?: "",
                            call.argument<String>("image"),
                        ),
                    )
                    // 08-sangat IV6: the Play install referrer, once. Answers
                    // null when Play has none or the service is missing.
                    "installReferrer" -> readInstallReferrer(result)
                    // 20-feedback FB5: the phone's make, model and Android
                    // version, sent with a message so a "not working" one
                    // says which phone it was.
                    "deviceModel" -> result.success(
                        "${Build.MANUFACTURER} ${Build.MODEL}, Android ${Build.VERSION.RELEASE}"
                    )
                    else -> result.notImplemented()
                }
            }
    }

    private fun installed(pkg: String): Boolean = try {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            packageManager.getPackageInfo(pkg, android.content.pm.PackageManager.PackageInfoFlags.of(0))
        } else {
            @Suppress("DEPRECATION")
            packageManager.getPackageInfo(pkg, 0)
        }
        true
    } catch (_: Exception) {
        false
    }

    private fun shareToPackage(pkg: String, text: String, image: String?): Boolean {
        if (pkg.isEmpty() || !installed(pkg)) return false
        return try {
            val intent = Intent(Intent.ACTION_SEND).setPackage(pkg).putExtra(Intent.EXTRA_TEXT, text)
            if (image != null) {
                val uri = androidx.core.content.FileProvider.getUriForFile(
                    this,
                    "$packageName.cards",
                    java.io.File(image),
                )
                intent.type = "image/png"
                intent.putExtra(Intent.EXTRA_STREAM, uri)
                intent.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            } else {
                intent.type = "text/plain"
            }
            startActivity(intent)
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun readInstallReferrer(result: MethodChannel.Result) {
        val client = InstallReferrerClient.newBuilder(this).build()
        var answered = false
        fun answer(value: String?) {
            if (answered) return
            answered = true
            runOnUiThread { result.success(value) }
            try {
                client.endConnection()
            } catch (_: Exception) {
            }
        }
        try {
            client.startConnection(object : InstallReferrerStateListener {
                override fun onInstallReferrerSetupFinished(responseCode: Int) {
                    if (responseCode == InstallReferrerClient.InstallReferrerResponse.OK) {
                        answer(
                            try {
                                client.installReferrer.installReferrer
                            } catch (_: Exception) {
                                null
                            },
                        )
                    } else {
                        answer(null)
                    }
                }

                override fun onInstallReferrerServiceDisconnected() {
                    answer(null)
                }
            })
        } catch (_: Exception) {
            answer(null)
        }
    }
}
