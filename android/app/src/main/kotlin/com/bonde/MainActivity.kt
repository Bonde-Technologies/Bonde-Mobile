package com.bonde

import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Exposes the per-flavor build configuration to Dart.
 *
 * `String.fromEnvironment` only sees values passed with `--dart-define`, which
 * is easy to forget and impossible to vary per Gradle flavor on its own. The
 * API host is exactly the kind of value that must differ per flavor, so it is
 * declared as a `buildConfigField` and read back here.
 *
 * Dart treats an empty or missing reply as "no opinion" and falls back to
 * `--dart-define` › `.env` › its own default, so platforms that do not
 * implement this channel need no changes.
 */
class MainActivity : FlutterFragmentActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "getFlavorConfig" -> result.success(
                    mapOf(
                        "apiUrl" to BuildConfig.API_URL,
                        "flavor" to BuildConfig.APP_FLAVOR_NAME,
                    ),
                )
                else -> result.notImplemented()
            }
        }
    }

    private companion object {
        const val CHANNEL = "bonde/flavor_config"
    }
}
