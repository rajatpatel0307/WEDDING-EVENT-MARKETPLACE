package com.example.event_app

import android.animation.ValueAnimator
import android.os.Build
import android.os.Bundle
import android.view.animation.DecelerateInterpolator
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var nativeSplashExited = Build.VERSION.SDK_INT < Build.VERSION_CODES.S
    private val launchWaiters = mutableListOf<MethodChannel.Result>()
    private var launchChannel: MethodChannel? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            splashScreen.setOnExitAnimationListener { splash ->
                if (!ValueAnimator.areAnimatorsEnabled()) {
                    splash.remove()
                    finishNativeLaunch()
                } else {
                    splash.animate()
                        .alpha(0f)
                        .setDuration(80L)
                        .setInterpolator(DecelerateInterpolator())
                        .withEndAction {
                            splash.remove()
                            finishNativeLaunch()
                        }
                        .start()
                }
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        launchChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "marrynest/launch"
        ).also { channel ->
            channel.setMethodCallHandler { call, result ->
                if (call.method != "waitForFirstDisplay") {
                    result.notImplemented()
                } else if (nativeSplashExited) {
                    result.success(null)
                } else {
                    launchWaiters.add(result)
                }
            }
        }
    }

    private fun finishNativeLaunch() {
        nativeSplashExited = true
        launchWaiters.forEach { it.success(null) }
        launchWaiters.clear()
    }

    override fun onDestroy() {
        launchChannel?.setMethodCallHandler(null)
        launchWaiters.forEach {
            it.error("ACTIVITY_DESTROYED", "Launch activity closed", null)
        }
        launchWaiters.clear()
        super.onDestroy()
    }
}
