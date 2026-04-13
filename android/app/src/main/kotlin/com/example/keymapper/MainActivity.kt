package com.example.keymapper

import android.content.ComponentName
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity: FlutterActivity() {
    private val METHOD_CHANNEL = "keymapper/service"
    private val EVENT_CHANNEL = "keymapper/events"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, METHOD_CHANNEL).setMethodCallHandler {
            call, result ->
            val service = KeyMapperAccessibilityService.instance
            
            when (call.method) {
                "setMappings" -> {
                    val payload = call.arguments as? Map<String, Any>
                    val profileName = payload?.get("profileName") as? String
                    val mappingsList = payload?.get("mappings") as? List<Map<String, Any>>
                    if (mappingsList != null && service != null) {
                        val configs = mappingsList.map {
                            KeyMapperAccessibilityService.KeyMappingConfig(
                                keyCode = it["keyCode"] as Int,
                                x = (it["x"] as Number).toFloat(),
                                y = (it["y"] as Number).toFloat(),
                                actionType = it["actionType"] as String,
                                holdIntervalMs = (it["holdIntervalMs"] as? Number)?.toLong() ?: 50L,
                                joystickRadius = (it["joystickRadius"] as? Number)?.toFloat() ?: 100f,
                                joystickDirection = it["joystickDirection"] as? String,
                                swipeEndX = (it["swipeEndX"] as? Number)?.toFloat(),
                                swipeEndY = (it["swipeEndY"] as? Number)?.toFloat(),
                                swipeDurationMs = (it["swipeDurationMs"] as? Number)?.toLong() ?: 300L
                            )
                        }
                        service.setMappings(profileName ?: "Unnamed", configs)
                        result.success(null)
                    } else {
                        result.error("UNAVAILABLE", "Service not running or payload null", null)
                    }
                }
                "setActive" -> {
                    val active = call.arguments as? Boolean ?: false
                    if (service != null) {
                        service.setActive(active)
                        result.success(null)
                    } else {
                        result.error("UNAVAILABLE", "Service not running", null)
                    }
                }
                "setMouseConfig" -> {
                    val payload = call.arguments as? Map<String, Any>
                    if (payload != null && service != null) {
                        val config = KeyMapperAccessibilityService.MouseConfig(
                            x = (payload["x"] as Number).toFloat(),
                            y = (payload["y"] as Number).toFloat(),
                            sensitivity = (payload["mouseSensitivity"] as? Number)?.toFloat() ?: 1.0f,
                            invertY = payload["invertY"] as? Boolean ?: false
                        )
                        service.setMouseConfig(config)
                        result.success(null)
                    } else {
                        result.error("UNAVAILABLE", "Service not running or payload null", null)
                    }
                }
                "checkPermissions" -> {
                    val overlay = android.provider.Settings.canDrawOverlays(this)
                    val accessibility = isAccessibilityServiceEnabled()
                    result.success(mapOf("overlay" to overlay, "accessibility" to accessibility))
                }
                "openOverlaySettings" -> {
                    val intent = Intent(android.provider.Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                        android.net.Uri.parse("package:$packageName"))
                    startActivity(intent)
                    result.success(null)
                }
                "openAccessibilitySettings" -> {
                    val intent = Intent(android.provider.Settings.ACTION_ACCESSIBILITY_SETTINGS)
                    startActivity(intent)
                    result.success(null)
                }
                "setAutoSwitchProfiles" -> {
                    val profiles = call.arguments as? List<Map<String, Any>>
                    if (profiles != null) {
                        val autoSwitchConfigs = mutableMapOf<String, OverlayService.AutoSwitchConfig>()
                        for (profile in profiles) {
                            val packageName = profile["packageName"] as? String ?: continue
                            val profileName = profile["name"] as? String ?: "Unnamed"
                            val mappingsList = profile["mappings"] as? List<Map<String, Any>> ?: emptyList()
                            
                            val configs = mappingsList.map {
                                KeyMapperAccessibilityService.KeyMappingConfig(
                                    keyCode = it["keyCode"] as Int,
                                    x = (it["x"] as Number).toFloat(),
                                    y = (it["y"] as Number).toFloat(),
                                    actionType = it["actionType"] as String,
                                    holdIntervalMs = (it["holdIntervalMs"] as? Number)?.toLong() ?: 50L,
                                    joystickRadius = (it["joystickRadius"] as? Number)?.toFloat() ?: 100f,
                                    joystickDirection = it["joystickDirection"] as? String,
                                    swipeEndX = (it["swipeEndX"] as? Number)?.toFloat(),
                                    swipeEndY = (it["swipeEndY"] as? Number)?.toFloat(),
                                    swipeDurationMs = (it["swipeDurationMs"] as? Number)?.toLong() ?: 300L
                                )
                            }
                            
                            val mouseMapping = mappingsList.find { it["actionType"] == "mouseMove" }
                            val mouseConfig = mouseMapping?.let {
                                KeyMapperAccessibilityService.MouseConfig(
                                    x = (it["x"] as Number).toFloat(),
                                    y = (it["y"] as Number).toFloat(),
                                    sensitivity = (it["mouseSensitivity"] as? Number)?.toFloat() ?: 1.0f,
                                    invertY = it["invertY"] as? Boolean ?: false
                                )
                            }
                            
                            autoSwitchConfigs[packageName] = OverlayService.AutoSwitchConfig(profileName, configs, mouseConfig)
                        }
                        OverlayService.instance?.setAutoSwitchProfiles(autoSwitchConfigs)
                        result.success(null)
                    } else {
                        result.error("BAD_ARGS", "Profiles list null", null)
                    }
                }
                else -> {
                    result.notImplemented()
                }
            }
        }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, EVENT_CHANNEL).setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    KeyMapperAccessibilityService.eventListener = { data ->
                        runOnUiThread { events?.success(data) }
                    }
                }

                override fun onCancel(arguments: Any?) {
                    KeyMapperAccessibilityService.eventListener = null
                }
            }
        )
    }

    private fun isAccessibilityServiceEnabled(): Boolean {
        val expectedServiceName = ComponentName(this, KeyMapperAccessibilityService::class.java)
        val enabledServices = android.provider.Settings.Secure.getString(
            contentResolver,
            android.provider.Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES
        ) ?: return false
        val colonSplitter = android.text.TextUtils.SimpleStringSplitter(':')
        colonSplitter.setString(enabledServices)
        while (colonSplitter.hasNext()) {
            val componentName = colonSplitter.next()
            if (componentName.equals(expectedServiceName.flattenToString(), ignoreCase = true)) {
                return true
            }
        }
        return false
    }
}
