package com.example.event_app

import android.animation.ValueAnimator
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import android.view.animation.DecelerateInterpolator
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var nativeSplashExited = Build.VERSION.SDK_INT < Build.VERSION_CODES.S
    private val launchWaiters = mutableListOf<MethodChannel.Result>()
    private var launchChannel: MethodChannel? = null
    private var notificationsChannel: MethodChannel? = null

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
        notificationsChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "marrynest/notifications"
        ).also { channel ->
            channel.setMethodCallHandler { call, result ->
                if (call.method == "openSettings") {
                    val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                            .putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                    } else {
                        Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                            Uri.parse("package:$packageName"))
                    }
                    startActivity(intent)
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }
        }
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
        notificationsChannel?.setMethodCallHandler(null)
        launchChannel?.setMethodCallHandler(null)
        launchWaiters.forEach {
            it.error("ACTIVITY_DESTROYED", "Launch activity closed", null)
        }
        launchWaiters.clear()
        super.onDestroy()
    }
}
