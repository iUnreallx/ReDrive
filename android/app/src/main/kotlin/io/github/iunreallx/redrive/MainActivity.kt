package io.github.iunreallx.redrive

import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterShellArgs

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        StartupRecovery.begin(applicationContext)
        super.onCreate(savedInstanceState)
    }

    override fun getFlutterShellArgs(): FlutterShellArgs =
        super.getFlutterShellArgs().apply {
            if (StartupRecovery.useSkia) {
                remove(FlutterShellArgs.ARG_ENABLE_IMPELLER)
                add(FlutterShellArgs.ARG_DISABLE_IMPELLER)
            }
        }

    override fun onFlutterUiDisplayed() {
        super.onFlutterUiDisplayed()
        StartupRecovery.firstFrame()
    }
}
