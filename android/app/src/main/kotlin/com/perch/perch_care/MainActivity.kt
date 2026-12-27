package com.perch.perch_care

import android.annotation.SuppressLint
import android.location.LocationManager
import android.os.Build
import android.os.CancellationSignal
import android.os.Handler
import android.os.Looper
import androidx.core.content.ContextCompat
import androidx.core.location.LocationManagerCompat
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
        // lib/src/services/location/android_location.dart가 부른다.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.perch.perch_care/location")
            .setMethodCallHandler { call, result ->
                if (call.method == "current") {
                    findLocation((call.arguments as Number).toLong(), result)
                } else {
                    result.notImplemented()
                }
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

    /**
     * 쓸 수 있는 방법 모두에 한 번씩 묻고 먼저 온 위치를 돌려준다. 못 찾으면 null.
     * 대략적인 위치 권한으로는 fused만 물으면 GPS를 켜지 않는다. 권한은 Dart가 먼저 확인한다.
     */
    @SuppressLint("MissingPermission")
    private fun findLocation(limitMs: Long, result: MethodChannel.Result) {
        val manager = getSystemService(LOCATION_SERVICE) as LocationManager
        // Android 10까지는 이 권한으로 쓸 수 없는 GPS가 목록에서 빠져 있다.
        val enabled = manager.getProviders(true)
        val providers = buildList {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) add(LocationManager.FUSED_PROVIDER)
            add(LocationManager.NETWORK_PROVIDER)
            add(LocationManager.GPS_PROVIDER)
        }.filter { it in enabled }

        val cancel = CancellationSignal()
        val timer = Handler(Looper.getMainLooper())
        var waiting = providers.size
        var done = false
        fun finish(found: List<Double>?) {
            if (done) return
            done = true
            timer.removeCallbacksAndMessages(null)
            cancel.cancel()
            result.success(found)
        }
        if (providers.isEmpty()) return finish(null)

        timer.postDelayed({ finish(null) }, limitMs)
        for (provider in providers) {
            try {
                LocationManagerCompat.getCurrentLocation(
                    manager, provider, cancel, ContextCompat.getMainExecutor(this)
                ) { location ->
                    waiting--
                    if (location != null) {
                        finish(listOf(location.latitude, location.longitude))
                    } else if (waiting == 0) {
                        finish(null)
                    }
                }
            } catch (_: SecurityException) {
                // 이 권한으로 못 쓰는 방법이다. 나머지로 찾는다.
                if (--waiting == 0) finish(null)
            }
        }
    }
}
