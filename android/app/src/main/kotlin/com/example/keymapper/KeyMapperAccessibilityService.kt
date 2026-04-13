package com.example.keymapper

import android.accessibilityservice.AccessibilityService
import android.accessibilityservice.GestureDescription
import android.graphics.Path
import android.view.accessibility.AccessibilityEvent
import android.view.KeyEvent
import android.view.MotionEvent
import kotlinx.coroutines.*
import java.util.concurrent.ConcurrentHashMap

class KeyMapperAccessibilityService : AccessibilityService() {

    private val serviceScope = CoroutineScope(Dispatchers.Main + Job())
    private var mappings: List<KeyMappingConfig> = emptyList()
    private var activeProfileName: String = "No Profile"
    private var mouseConfig: MouseConfig? = null
    private var isActive: Boolean = false

    // State for Hold and Joystick
    private val activeGestures = ConcurrentHashMap<Int, Job>()
    private val pressedJoystickKeys = mutableSetOf<Int>()

    data class KeyMappingConfig(
        val keyCode: Int,
        val x: Float,
        val y: Float,
        val actionType: String,
        val holdIntervalMs: Long = 50,
        val joystickRadius: Float = 100f,
        val joystickDirection: String? = null,
        val swipeEndX: Float? = null,
        val swipeEndY: Float? = null,
        val swipeDurationMs: Long = 300,
        val mouseSensitivity: Float = 1.0f,
        val invertY: Boolean = false
    )

    data class MouseConfig(
        val x: Float,
        val y: Float,
        val sensitivity: Float = 1.0f,
        val invertY: Boolean = false
    )

    companion object {
        var instance: KeyMapperAccessibilityService? = null
        var eventListener: ((Map<String, Any>) -> Unit)? = null
    }

    override fun onServiceConnected() {
        super.onServiceConnected()
        instance = this
        // TODO: Load mappings from SharedPreferences initially
    }

    override fun onKeyEvent(event: KeyEvent?): Boolean {
        if (!isActive || event == null) return false

        val config = mappings.find { it.keyCode == event.keyCode } ?: return false

        // Broadcast intercepted event
        val eventData = mutableMapOf<String, Any>(
            "type" to "keyIntercepted",
            "keyCode" to event.keyCode,
            "action" to event.action
        )
        eventListener?.invoke(eventData)

        when (event.action) {
            KeyEvent.ACTION_DOWN -> {
                if (event.repeatCount == 0) {
                    handleKeyDown(config)
                }
                return true
            }
            KeyEvent.ACTION_UP -> {
                handleKeyUp(config)
                return true
            }
        }
        return false
    }

    private fun handleKeyDown(config: KeyMappingConfig) {
        when (config.actionType) {
            "tap" -> injectTap(config.x, config.y)
            "hold" -> startHold(config)
            "joystick" -> {
                pressedJoystickKeys.add(config.keyCode)
                updateJoystick()
            }
            "swipe" -> injectSwipe(config)
        }
    }

    private fun handleKeyUp(config: KeyMappingConfig) {
        when (config.actionType) {
            "hold" -> stopHold(config.keyCode)
            "joystick" -> {
                pressedJoystickKeys.remove(config.keyCode)
                updateJoystick()
            }
        }
    }

    private fun injectTap(x: Float, y: Float) {
        val path = Path()
        path.moveTo(x, y)
        val stroke = GestureDescription.StrokeDescription(path, 0, 50)
        dispatchGesture(GestureDescription.Builder().addStroke(stroke).build(), null, null)
    }

    private fun startHold(config: KeyMappingConfig) {
        stopHold(config.keyCode)
        val job = serviceScope.launch {
            while (isActive) {
                injectTap(config.x, config.y)
                delay(config.holdIntervalMs)
            }
        }
        activeGestures[config.keyCode] = job
    }

    private fun stopHold(keyCode: Int) {
        activeGestures.remove(keyCode)?.cancel()
    }

    private fun injectSwipe(config: KeyMappingConfig) {
        val endX = config.swipeEndX ?: return
        val endY = config.swipeEndY ?: return
        val path = Path()
        path.moveTo(config.x, config.y)
        path.lineTo(endX, endY)
        val stroke = GestureDescription.StrokeDescription(path, 0, config.swipeDurationMs)
        dispatchGesture(GestureDescription.Builder().addStroke(stroke).build(), null, null)
    }

    private var joystickJob: Job? = null

    private fun updateJoystick() {
        joystickJob?.cancel()
        if (pressedJoystickKeys.isEmpty()) return

        val joystickMappings = mappings.filter { it.actionType == "joystick" && pressedJoystickKeys.contains(it.keyCode) }
        if (joystickMappings.isEmpty()) return

        // Assume all active joystick keys belong to the same joystick (sharing first center/radius)
        val base = joystickMappings.first()
        val centerX = base.x
        val centerY = base.y
        val radius = base.joystickRadius

        joystickJob = serviceScope.launch {
            while (isActive && pressedJoystickKeys.isNotEmpty()) {
                var dx = 0f
                var dy = 0f

                for (config in joystickMappings) {
                    when (config.joystickDirection) {
                        "up" -> dy -= 1f
                        "down" -> dy += 1f
                        "left" -> dx -= 1f
                        "right" -> dx += 1f
                    }
                }

                // Normalize vector
                val length = Math.sqrt((dx * dx + dy * dy).toDouble()).toFloat()
                if (length > 0) {
                    dx /= length
                    dy /= length
                }

                val targetX = centerX + dx * radius
                val targetY = centerY + dy * radius

                // For joystick, we use a very short tap or a "swipe" that starts and ends at the same place
                // Actually, a 16ms stroke is good for continuous movement
                val path = Path()
                path.moveTo(targetX, targetY)
                val stroke = GestureDescription.StrokeDescription(path, 0, 16)
                dispatchGesture(GestureDescription.Builder().addStroke(stroke).build(), null, null)

                delay(16) // ~60fps injection
            }
        }
    }

    fun setMappings(profileName: String, newMappings: List<KeyMappingConfig>) {
        activeProfileName = profileName
        mappings = newMappings
        
        // Notify any listeners (e.g. OverlayService) about profile change
        val eventData = mapOf<String, Any>(
            "type" to "profileChanged",
            "profileName" to profileName
        )
        eventListener?.invoke(eventData)
    }

    fun setMouseConfig(config: MouseConfig) {
        mouseConfig = config
    }

    fun setActive(active: Boolean) {
        isActive = active
        if (!active) {
            activeGestures.values.forEach { it.cancel() }
            activeGestures.clear()
            pressedJoystickKeys.clear()
        }
        
        // Notify any listeners (e.g. OverlayService) about state change
        val eventData = mapOf<String, Any>(
            "type" to "activeStateChanged",
            "isActive" to active
        )
        eventListener?.invoke(eventData)
    }

    fun getCurrentPackage(): String? {
        return rootInActiveWindow?.packageName?.toString()
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        // We can also listen to TYPE_WINDOW_STATE_CHANGED for faster detection
        if (event?.eventType == AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) {
            val packageName = event.packageName?.toString()
            if (packageName != null) {
                // Potential hook for instant auto-switch
            }
        }
    }
    override fun onInterrupt() {}

    override fun onGenericMotionEvent(event: MotionEvent?): Boolean {
        if (isActive && event != null && event.source == android.view.InputDevice.SOURCE_MOUSE) {
            val dx = event.getAxisValue(MotionEvent.AXIS_RELATIVE_X)
            val dy = event.getAxisValue(MotionEvent.AXIS_RELATIVE_Y)
            if (dx != 0f || dy != 0f) {
                onMouseDelta(dx, dy)
                return true
            }
        }
        return super.onGenericMotionEvent(event)
    }

    fun onMouseDelta(dx: Float, dy: Float) {
        if (!isActive) return
        val config = mouseConfig ?: return
        
        val sensitivity = config.sensitivity
        val finalDx = dx * sensitivity
        val finalDy = if (config.invertY) -dy * sensitivity else dy * sensitivity

        val path = Path()
        path.moveTo(config.x, config.y)
        path.lineTo(config.x + finalDx, config.y + finalDy)
        
        val stroke = GestureDescription.StrokeDescription(path, 0, 16)
        dispatchGesture(GestureDescription.Builder().addStroke(stroke).build(), null, null)
    }

    override fun onDestroy() {
        super.onDestroy()
        serviceScope.cancel()
        instance = null
    }
}
