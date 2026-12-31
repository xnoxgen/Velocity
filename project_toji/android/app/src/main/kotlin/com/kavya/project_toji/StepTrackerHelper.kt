package com.kavya.project_toji

import android.Manifest
import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.net.Uri
import android.os.Build
import android.os.OutcomeReceiver
import android.provider.Settings
import androidx.annotation.RequiresApi
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import android.health.connect.AggregateRecordsRequest
import android.health.connect.AggregateRecordsResponse
import android.health.connect.HealthConnectException
import android.health.connect.HealthConnectManager
import android.health.connect.TimeInstantRangeFilter
import android.health.connect.datatypes.StepsRecord
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneId

class StepTrackerHelper(
    private val activity: Activity,
    messenger: BinaryMessenger,
) : MethodChannel.MethodCallHandler, EventChannel.StreamHandler, SensorEventListener {

    companion object {
        const val METHOD_CHANNEL = "com.kavya.project_toji/steps"
        const val EVENT_CHANNEL = "com.kavya.project_toji/steps_stream"

        private const val REQ_STEPS = 4101
        private const val REQ_HEALTH = 4102
        private const val REQ_ALL = 4103
        private const val REQ_HEALTH_CONNECT = 4104

        private const val HEALTH_READ_STEPS = "android.permission.health.READ_STEPS"
        private const val HEALTH_WRITE_STEPS = "android.permission.health.WRITE_STEPS"
    }

    private val methodChannel = MethodChannel(messenger, METHOD_CHANNEL)
    private val eventChannel = EventChannel(messenger, EVENT_CHANNEL)
    private val sensorManager = activity.getSystemService(Context.SENSOR_SERVICE) as? SensorManager

    private var eventSink: EventChannel.EventSink? = null
    private var pendingPermissionResult: MethodChannel.Result? = null
    private var pendingRequestHealthConnectAfterRuntime = false
    private var sensorRegistered = false

    init {
        methodChannel.setMethodCallHandler(this)
        eventChannel.setStreamHandler(this)
    }

    fun dispose() {
        stopSensorListening()
        methodChannel.setMethodCallHandler(null)
        eventChannel.setStreamHandler(null)
        pendingPermissionResult = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "getPermissionStatus" -> result.success(buildPermissionStatus())
            "requestStepsPermission" -> requestStepsPermission(result)
            "requestHealthPermission" -> requestHealthPermission(result)
            "requestAllPermissions" -> requestAllPermissions(result)
            "startStepSensor" -> {
                val started = startSensorListening()
                result.success(started)
            }
            "stopStepSensor" -> {
                stopSensorListening()
                result.success(true)
            }
            "readTodayHealthSteps" -> readHealthSteps(days = 1, result = result)
            "readHealthStepsHistory" -> {
                val days = (call.argument<Int>("days") ?: 14).coerceIn(1, 365)
                readHealthStepsHistory(days = days, result = result)
            }
            "openAppSettings" -> {
                openAppSettings()
                result.success(true)
            }
            else -> result.notImplemented()
        }
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
        startSensorListening()
    }

    override fun onCancel(arguments: Any?) {
        eventSink = null
        stopSensorListening()
    }

    private fun hasStepsPermission(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) return true
        return ContextCompat.checkSelfPermission(
            activity,
            Manifest.permission.ACTIVITY_RECOGNITION,
        ) == PackageManager.PERMISSION_GRANTED
    }

    private fun hasBodySensorsPermission(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return true
        return ContextCompat.checkSelfPermission(
            activity,
            Manifest.permission.BODY_SENSORS,
        ) == PackageManager.PERMISSION_GRANTED
    }

    private fun hasHealthConnectPermission(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.UPSIDE_DOWN_CAKE) return false
        return ContextCompat.checkSelfPermission(
            activity,
            HEALTH_READ_STEPS,
        ) == PackageManager.PERMISSION_GRANTED
    }

    private fun isHealthConnectAvailable(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.UPSIDE_DOWN_CAKE) return false
        val hcm = activity.getSystemService(HealthConnectManager::class.java)
        return hcm != null
    }

    private fun hasHardwareStepSensor(): Boolean {
        val manager = sensorManager ?: return false
        return manager.getDefaultSensor(Sensor.TYPE_STEP_COUNTER) != null ||
            manager.getDefaultSensor(Sensor.TYPE_STEP_DETECTOR) != null
    }

    private fun buildPermissionStatus(): Map<String, Any> {
        val stepsGranted = hasStepsPermission()
        val bodySensorsGranted = hasBodySensorsPermission()
        val healthConnectGranted = hasHealthConnectPermission()
        val healthConnectAvailable = isHealthConnectAvailable()
        val healthGranted = if (healthConnectAvailable) healthConnectGranted else bodySensorsGranted
        return mapOf(
            "stepsGranted" to stepsGranted,
            "healthGranted" to healthGranted,
            "bodySensorsGranted" to bodySensorsGranted,
            "healthConnectGranted" to healthConnectGranted,
            "healthConnectAvailable" to healthConnectAvailable,
            "hasStepSensor" to hasHardwareStepSensor(),
        )
    }

    private fun requestStepsPermission(result: MethodChannel.Result) {
        if (hasStepsPermission() || Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            result.success(buildPermissionStatus())
            return
        }
        if (pendingPermissionResult != null) {
            result.error("PERMISSION_IN_PROGRESS", "Another permission request is active.", null)
            return
        }
        pendingPermissionResult = result
        pendingRequestHealthConnectAfterRuntime = false
        ActivityCompat.requestPermissions(
            activity,
            arrayOf(Manifest.permission.ACTIVITY_RECOGNITION),
            REQ_STEPS,
        )
    }

    private fun requestHealthPermission(result: MethodChannel.Result) {
        if (pendingPermissionResult != null) {
            result.error("PERMISSION_IN_PROGRESS", "Another permission request is active.", null)
            return
        }
        if (isHealthConnectAvailable()) {
            if (!hasHealthConnectPermission()) {
                pendingPermissionResult = result
                launchHealthConnectPermissions()
                return
            }
            result.success(buildPermissionStatus())
            return
        }
        if (!hasBodySensorsPermission() && Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            pendingPermissionResult = result
            pendingRequestHealthConnectAfterRuntime = false
            ActivityCompat.requestPermissions(
                activity,
                arrayOf(Manifest.permission.BODY_SENSORS),
                REQ_HEALTH,
            )
            return
        }
        result.success(buildPermissionStatus())
    }

    private fun requestAllPermissions(result: MethodChannel.Result) {
        if (pendingPermissionResult != null) {
            result.error("PERMISSION_IN_PROGRESS", "Another permission request is active.", null)
            return
        }
        val toRequest = mutableListOf<String>()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q && !hasStepsPermission()) {
            toRequest.add(Manifest.permission.ACTIVITY_RECOGNITION)
        }
        if (!isHealthConnectAvailable() &&
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.M &&
            !hasBodySensorsPermission()
        ) {
            toRequest.add(Manifest.permission.BODY_SENSORS)
        }
        val needHealthConnect = isHealthConnectAvailable() && !hasHealthConnectPermission()

        if (toRequest.isNotEmpty()) {
            pendingPermissionResult = result
            pendingRequestHealthConnectAfterRuntime = needHealthConnect
            ActivityCompat.requestPermissions(activity, toRequest.toTypedArray(), REQ_ALL)
            return
        }

        if (needHealthConnect) {
            pendingPermissionResult = result
            launchHealthConnectPermissions()
            return
        }

        result.success(buildPermissionStatus())
    }

    private fun launchHealthConnectPermissions() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            completePendingPermission()
            return
        }
        ActivityCompat.requestPermissions(
            activity,
            arrayOf(HEALTH_READ_STEPS, HEALTH_WRITE_STEPS),
            REQ_HEALTH_CONNECT,
        )
    }

    fun onRequestPermissionsResult(
        requestCode: Int,
        @Suppress("UNUSED_PARAMETER") permissions: Array<out String>,
        @Suppress("UNUSED_PARAMETER") grantResults: IntArray,
    ): Boolean {
        if (requestCode != REQ_STEPS &&
            requestCode != REQ_HEALTH &&
            requestCode != REQ_ALL &&
            requestCode != REQ_HEALTH_CONNECT
        ) {
            return false
        }
        if (requestCode != REQ_HEALTH_CONNECT &&
            pendingRequestHealthConnectAfterRuntime &&
            isHealthConnectAvailable() &&
            !hasHealthConnectPermission()
        ) {
            pendingRequestHealthConnectAfterRuntime = false
            launchHealthConnectPermissions()
            return true
        }
        pendingRequestHealthConnectAfterRuntime = false
        if (hasStepsPermission()) {
            startSensorListening()
        }
        completePendingPermission()
        return true
    }

    fun onActivityResult(requestCode: Int): Boolean {
        if (requestCode != REQ_HEALTH_CONNECT) return false
        completePendingPermission()
        return true
    }

    private fun completePendingPermission() {
        val cb = pendingPermissionResult
        pendingPermissionResult = null
        cb?.success(buildPermissionStatus())
    }

    private fun startSensorListening(): Boolean {
        if (!hasStepsPermission()) return false
        if (sensorRegistered) return true
        val manager = sensorManager ?: return false

        val counter = manager.getDefaultSensor(Sensor.TYPE_STEP_COUNTER)
        if (counter != null) {
            sensorRegistered = manager.registerListener(
                this,
                counter,
                SensorManager.SENSOR_DELAY_UI,
            )
            return sensorRegistered
        }

        val detector = manager.getDefaultSensor(Sensor.TYPE_STEP_DETECTOR)
        if (detector != null) {
            sensorRegistered = manager.registerListener(
                this,
                detector,
                SensorManager.SENSOR_DELAY_UI,
            )
            return sensorRegistered
        }

        return false
    }

    private fun stopSensorListening() {
        if (!sensorRegistered) return
        sensorManager?.unregisterListener(this)
        sensorRegistered = false
    }

    override fun onSensorChanged(event: SensorEvent?) {
        val sensorEvent = event ?: return
        val type = sensorEvent.sensor.type
        if (type == Sensor.TYPE_STEP_COUNTER && sensorEvent.values.isNotEmpty()) {
            val totalSinceBoot = sensorEvent.values[0].toLong().coerceAtLeast(0L)
            eventSink?.success(
                mapOf(
                    "type" to "counter",
                    "value" to totalSinceBoot,
                ),
            )
        } else if (type == Sensor.TYPE_STEP_DETECTOR && sensorEvent.values.isNotEmpty()) {
            val delta = sensorEvent.values[0].toLong().coerceAtLeast(1L)
            eventSink?.success(
                mapOf(
                    "type" to "detector",
                    "delta" to delta,
                ),
            )
        }
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {
        // No action required.
    }

    private fun openAppSettings() {
        val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
            data = Uri.fromParts("package", activity.packageName, null)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        activity.startActivity(intent)
    }

    private fun readHealthSteps(days: Int, result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.UPSIDE_DOWN_CAKE || !hasHealthConnectPermission()) {
            result.success(null)
            return
        }
        val zone = ZoneId.systemDefault()
        val start = LocalDate.now(zone).minusDays((days - 1).toLong()).atStartOfDay(zone).toInstant()
        val end = Instant.now()
        HealthConnectApi34Bridge.aggregateSteps(activity, start, end) { count ->
            result.success(count)
        }
    }

    private fun readHealthStepsHistory(days: Int, result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.UPSIDE_DOWN_CAKE || !hasHealthConnectPermission()) {
            result.success(emptyMap<String, Int>())
            return
        }
        val zone = ZoneId.systemDefault()
        val today = LocalDate.now(zone)
        val out = linkedMapOf<String, Int>()
        var remaining = days
        for (i in 0 until days) {
            val date = today.minusDays(i.toLong())
            val key = date.toString()
            val start = date.atStartOfDay(zone).toInstant()
            val end = if (i == 0) Instant.now() else date.plusDays(1).atStartOfDay(zone).toInstant()
            HealthConnectApi34Bridge.aggregateSteps(activity, start, end) { count ->
                if (count != null) {
                    out[key] = count.toInt()
                }
                remaining -= 1
                if (remaining == 0) {
                    result.success(out)
                }
            }
        }
    }
}

@RequiresApi(Build.VERSION_CODES.UPSIDE_DOWN_CAKE)
private object HealthConnectApi34Bridge {
    fun aggregateSteps(
        activity: Activity,
        start: Instant,
        end: Instant,
        onComplete: (Long?) -> Unit,
    ) {
        val manager = activity.getSystemService(HealthConnectManager::class.java)
        if (manager == null) {
            onComplete(null)
            return
        }
        try {
            val filter = TimeInstantRangeFilter.Builder()
                .setStartTime(start)
                .setEndTime(end)
                .build()
            val request = AggregateRecordsRequest.Builder<Long>(filter)
                .addAggregationType(StepsRecord.STEPS_COUNT_TOTAL)
                .build()

            manager.aggregate(
                request,
                activity.mainExecutor,
                object : OutcomeReceiver<AggregateRecordsResponse<Long>, HealthConnectException> {
                    override fun onResult(response: AggregateRecordsResponse<Long>) {
                        val total = response.get(StepsRecord.STEPS_COUNT_TOTAL)
                        onComplete(total)
                    }

                    override fun onError(error: HealthConnectException) {
                        onComplete(null)
                    }
                },
            )
        } catch (_: SecurityException) {
            onComplete(null)
        } catch (_: Exception) {
            onComplete(null)
        }
    }
}
