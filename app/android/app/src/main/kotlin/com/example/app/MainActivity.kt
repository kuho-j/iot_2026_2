package com.example.app

import android.content.pm.PackageManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.example.app.manifest"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler {call, result ->
            if (call.method == "getMetaData") {
                val key = call.argument<String>("key")
                val value = getMetaDataValue(key)
                if (value != null) {
                    result.success(value)
                }
                else {
                    result.error("UNAVAILABLE", "Meta-data not found.", null)
                }
            }
            else {
                result.notImplemented()
            }
        }
    }

    private fun getMetaDataValue(key: String?) : String? {
        if (key == null) return null
        return try {
            val appInfo = packageManager.getApplicationInfo(packageName, packageManager.GET_META_DATA)
            appInfo.metaData?.getString(key)
        }
        catch (e: Exception) {
            null
        }
    }
}