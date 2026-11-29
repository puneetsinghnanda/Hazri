package app.hazri

import android.app.Activity
import android.content.Context
import android.os.Build
import com.google.android.play.core.appupdate.AppUpdateManager
import com.google.android.play.core.appupdate.AppUpdateManagerFactory
import com.google.android.play.core.appupdate.AppUpdateOptions
import com.google.android.play.core.install.InstallStateUpdatedListener
import com.google.android.play.core.install.model.AppUpdateType
import com.google.android.play.core.install.model.InstallStatus
import com.google.android.play.core.install.model.UpdateAvailability
import com.google.android.play.core.review.ReviewManagerFactory
import io.flutter.plugin.common.MethodChannel

/**
 * Google Play's in-app updates and rating card (17-app-updates.md,
 * 18-rate-app.md), called straight from Hazri's own Android code, as the
 * install referrer is, rather than through a plugin. Nothing here sends
 * anything for Hazri: both talk only to the Play Store app on the phone.
 */
class PlayCore(private val activity: Activity, private val channel: MethodChannel) {
    private val updates: AppUpdateManager by lazy { AppUpdateManagerFactory.create(activity) }
    private var listening = false

    // AU4: the download's progress and its end, sent to Dart as they happen.
    private val listener = InstallStateUpdatedListener { state ->
        activity.runOnUiThread {
            channel.invokeMethod(
                "updateState",
                mapOf(
                    "status" to when (state.installStatus()) {
                        InstallStatus.DOWNLOADING -> "downloading"
                        InstallStatus.DOWNLOADED -> "downloaded"
                        InstallStatus.INSTALLING -> "installing"
                        InstallStatus.FAILED -> "failed"
                        InstallStatus.CANCELED -> "canceled"
                        else -> "pending"
                    },
                    "done" to state.bytesDownloaded(),
                    "total" to state.totalBytesToDownload(),
                ),
            )
        }
    }

    /** AU-5, RA6: only an install from the Play Store can update or rate here. */
    fun isFromPlay(): Boolean {
        val pm = activity.packageManager
        val installer = try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                pm.getInstallSourceInfo(activity.packageName).installingPackageName
            } else {
                @Suppress("DEPRECATION")
                pm.getInstallerPackageName(activity.packageName)
            }
        } catch (_: Exception) {
            null
        }
        return installer == "com.android.vending"
    }

    /** AU2: is a flexible update waiting, and has one already downloaded. */
    fun check(result: MethodChannel.Result) {
        try {
            updates.appUpdateInfo
                .addOnSuccessListener { info ->
                    result.success(
                        mapOf(
                            "available" to (
                                info.updateAvailability() == UpdateAvailability.UPDATE_AVAILABLE &&
                                    info.isUpdateTypeAllowed(AppUpdateType.FLEXIBLE)
                                ),
                            "downloaded" to (info.installStatus() == InstallStatus.DOWNLOADED),
                            "versionCode" to info.availableVersionCode(),
                        ),
                    )
                }
                .addOnFailureListener { result.success(mapOf("available" to false, "downloaded" to false)) }
        } catch (_: Exception) {
            result.success(mapOf("available" to false, "downloaded" to false))
        }
    }

    /** AU3 option B: Play's own sheet. The answer comes back through [onActivityResult]. */
    fun start(result: MethodChannel.Result) {
        try {
            updates.appUpdateInfo
                .addOnSuccessListener { info ->
                    if (info.updateAvailability() != UpdateAvailability.UPDATE_AVAILABLE ||
                        !info.isUpdateTypeAllowed(AppUpdateType.FLEXIBLE)
                    ) {
                        result.success(false)
                        return@addOnSuccessListener
                    }
                    if (!listening) {
                        updates.registerListener(listener)
                        listening = true
                    }
                    val started = updates.startUpdateFlowForResult(
                        info,
                        activity,
                        AppUpdateOptions.newBuilder(AppUpdateType.FLEXIBLE).build(),
                        REQUEST_UPDATE,
                    )
                    result.success(started)
                }
                .addOnFailureListener { result.success(false) }
        } catch (_: Exception) {
            result.success(false)
        }
    }

    /** Play's sheet answered: Update (true) or No thanks (false). */
    fun onActivityResult(requestCode: Int, resultCode: Int): Boolean {
        if (requestCode != REQUEST_UPDATE) return false
        channel.invokeMethod("updateAccepted", resultCode == Activity.RESULT_OK)
        return true
    }

    /** AU5: Restart, or the app going to the background with it downloaded. */
    fun complete(result: MethodChannel.Result) {
        try {
            updates.completeUpdate()
            result.success(true)
        } catch (_: Exception) {
            result.success(false)
        }
    }

    /** RA1: ask Play for its rating card. Play decides whether it shows (18 §1). */
    fun requestReview(result: MethodChannel.Result) {
        try {
            val manager = ReviewManagerFactory.create(activity as Context)
            manager.requestReviewFlow().addOnCompleteListener { request ->
                if (!request.isSuccessful) {
                    result.success(false)
                    return@addOnCompleteListener
                }
                manager.launchReviewFlow(activity, request.result).addOnCompleteListener { result.success(true) }
            }
        } catch (_: Exception) {
            result.success(false)
        }
    }

    fun dispose() {
        if (listening) {
            updates.unregisterListener(listener)
            listening = false
        }
    }

    companion object {
        const val REQUEST_UPDATE = 4711
    }
}
