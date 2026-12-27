package com.perch.perch_care

import com.google.android.gms.common.ConnectionResult
import com.google.android.gms.common.GoogleApiAvailabilityLight
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // lib/src/services/google/google_services.dart가 부른다.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.perch.perch_care/google_services")
            .setMethodCallHandler { call, result ->
                if (call.method == "isAvailable") result.success(hasGoogleServices()) else result.notImplemented()
            }
    }

    /** 업데이트하면 쓸 수 있는 휴대폰은 있는 것으로 본다. */
    private fun hasGoogleServices(): Boolean =
        when (GoogleApiAvailabilityLight.getInstance().isGooglePlayServicesAvailable(this)) {
            ConnectionResult.SERVICE_MISSING,
            ConnectionResult.SERVICE_DISABLED,
            ConnectionResult.SERVICE_INVALID -> false
            else -> true
        }
}
