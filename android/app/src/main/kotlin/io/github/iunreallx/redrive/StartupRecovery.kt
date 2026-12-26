package io.github.iunreallx.redrive

import android.app.ActivityManager
import android.app.ApplicationExitInfo
import android.content.Context
import android.content.SharedPreferences
import android.os.Build
import android.os.Process
import android.util.Log
import com.google.firebase.crashlytics.FirebaseCrashlytics

// Flutter selects a renderer once per process, not once per Activity.
internal object StartupRecovery {
    private var started = false
    private var pending: SharedPreferences? = null
    var useSkia = false
        private set

    fun begin(context: Context) {
        val api = Build.VERSION.SDK_INT
        if (started || api < 29) return
        started = true
        val prefs = context.getSharedPreferences("startup_recovery", Context.MODE_PRIVATE)
        val version = context.packageManager.getPackageInfo(context.packageName, 0).longVersionCode
        val sameBuild = prefs.getLong("version", -1) == version
        val pid = prefs.getInt("pid", 0)
        val previousPending = sameBuild && pid > 0
        val previousSkia = sameBuild && prefs.getBoolean("skia", false)
        val sdk = runCatching { FirebaseCrashlytics.getInstance() }.getOrNull()
        val crashed = previousPending && runCatching {
            if (api >= 30) {
                val since = prefs.getLong("since", Long.MAX_VALUE)
                val exit = context.getSystemService(ActivityManager::class.java)
                    .getHistoricalProcessExitReasons(context.packageName, pid, 1)
                    .firstOrNull()
                exit != null && exit.pid == pid && exit.processName == context.packageName &&
                    exit.timestamp >= since && exit.reason == ApplicationExitInfo.REASON_CRASH_NATIVE
            } else {
                sdk?.didCrashOnPreviousExecution() == true
            }
        }.getOrDefault(false)
        val count = if (crashed) prefs.getInt("count", 0) + 1 else 0
        useSkia = StartupPolicy.chooseSkia(api, previousSkia, crashed, count)
        // Persist before engine creation. A crash can kill the process immediately.
        prefs.edit().putLong("version", version).putInt("pid", Process.myPid())
            .putLong("since", System.currentTimeMillis()).putInt("count", count)
            .putBoolean("skia", useSkia).commit()
        pending = prefs
        Log.i("StartupRecovery", "earlyCrash=$crashed count=$count forceSkia=$useSkia")
        sdk?.setCustomKey("startup_completed", false)
        sdk?.setCustomKey("renderer_mode", if (useSkia) "skia_fallback" else "default")
        sdk?.setCustomKey("startup_crash_count", count)
        sdk?.setCustomKey("previous_skia_failed", previousSkia && crashed)
    }

    fun firstFrame() {
        val prefs = pending ?: return
        pending = null
        prefs.edit().remove("pid").remove("since").remove("count").apply()
        runCatching { FirebaseCrashlytics.getInstance().setCustomKey("startup_completed", true) }
    }
}
