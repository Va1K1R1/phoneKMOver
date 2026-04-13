package com.example.keymapper

import android.app.*
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.Color
import android.graphics.PixelFormat
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.WindowManager
import android.widget.Button
import android.widget.LinearLayout
import android.widget.TextView
import androidx.core.app.NotificationCompat

class OverlayService : Service() {

    private lateinit var windowManager: WindowManager
    private lateinit var hudView: View
    private lateinit var profileText: TextView
    private lateinit var toggleBtn: Button
    private lateinit var expandBtn: Button
    private lateinit var controlLayout: LinearLayout
    private lateinit var prefs: SharedPreferences
    private var isExpanded = true
    private var autoSwitchProfiles: MutableMap<String, AutoSwitchConfig> = mutableMapOf()
    private val handler = Handler(Looper.getMainLooper())
    private val pollRunnable = object : Runnable {
        override fun run() {
            checkAutoSwitch()
            handler.postDelayed(this, 2000)
        }
    }

    data class AutoSwitchConfig(
        val profileName: String,
        val mappings: List<KeyMapperAccessibilityService.KeyMappingConfig>,
        val mouseConfig: KeyMapperAccessibilityService.MouseConfig?
    )

    override fun onCreate() {
        super.onCreate()
        instance = this
        windowManager = getSystemService(Context.WINDOW_SERVICE) as WindowManager
        prefs = getSharedPreferences("overlay_prefs", Context.MODE_PRIVATE)
        prefs.edit().putBoolean("service_active", true).apply()
        createNotificationChannel()
        startForeground(1, createNotification("No Active Profile"))
        initHud()
        handler.post(pollRunnable)
    }

    private fun checkAutoSwitch() {
        val a11y = KeyMapperAccessibilityService.instance ?: return
        val currentPackage = a11y.getCurrentPackage() ?: return
        
        val config = autoSwitchProfiles[currentPackage] ?: return
        
        // If it's already the active profile, don't do anything
        if (a11y.isActive && a11y.instance?.let { true } == true && profileText.text == config.profileName) return

        // Auto-switch!
        a11y.setMappings(config.profileName, config.mappings)
        config.mouseConfig?.let { a11y.setMouseConfig(it) }
        a11y.setActive(true)
        
        // Notify Flutter side about auto-switch
        val eventData = mapOf<String, Any>(
            "type" to "profileAutoSwitched",
            "profileName" to config.profileName,
            "packageName" to currentPackage
        )
        KeyMapperAccessibilityService.eventListener?.invoke(eventData)
    }

    fun setAutoSwitchProfiles(profiles: Map<String, AutoSwitchConfig>) {
        autoSwitchProfiles.clear()
        autoSwitchProfiles.putAll(profiles)
    }

    companion object {
        var instance: OverlayService? = null
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                "overlay_channel",
                "Overlay Service",
                NotificationManager.IMPORTANCE_LOW
            )
            val manager = getSystemService(NotificationManager::class.java)
            manager.createNotificationChannel(channel)
        }
    }

    private fun createNotification(profileName: String): Notification {
        val stopIntent = Intent(this, OverlayService::class.java).apply {
            action = "STOP_SERVICE"
        }
        val stopPendingIntent = PendingIntent.getService(
            this, 0, stopIntent,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        )

        return NotificationCompat.Builder(this, "overlay_channel")
            .setContentTitle("FPS KeyMapper HUD")
            .setContentText("Active Profile: $profileName")
            .setSmallIcon(android.R.drawable.ic_menu_info_details)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .addAction(android.R.drawable.ic_menu_close_clear_cancel, "Disable", stopPendingIntent)
            .build()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == "STOP_SERVICE") {
            prefs.edit().putBoolean("service_active", false).apply()
            stopSelf()
        }
        return START_STICKY
    }

    private fun initHud() {
        hudView = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setBackgroundColor(Color.argb(150, 0, 0, 0))
            setPadding(10, 10, 10, 10)
        }

        expandBtn = Button(this).apply {
            text = "X" // Close/Collapse
            textSize = 12f
            layoutParams = LinearLayout.LayoutParams(100, 100)
            setOnClickListener {
                toggleExpand()
            }
        }
        (hudView as LinearLayout).addView(expandBtn)

        controlLayout = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            visibility = View.VISIBLE
        }
        (hudView as LinearLayout).addView(controlLayout)

        profileText = TextView(this).apply {
            text = "FPS KeyMapper"
            setTextColor(Color.WHITE)
            setPadding(10, 10, 10, 10)
        }
        controlLayout.addView(profileText)

        toggleBtn = Button(this).apply {
            text = if (KeyMapperAccessibilityService.instance?.isActive == true) "OFF" else "ON"
            setOnClickListener {
                KeyMapperAccessibilityService.instance?.let {
                    it.setActive(!it.isActive)
                }
            }
        }
        controlLayout.addView(toggleBtn)

        val backBtn = Button(this).apply {
            text = "APP"
            setOnClickListener {
                val intent = Intent(this@OverlayService, MainActivity::class.java).apply {
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_REORDER_TO_FRONT)
                }
                startActivity(intent)
            }
        }
        controlLayout.addView(backBtn)

        // Register for eventListener
        KeyMapperAccessibilityService.eventListener = { data ->
            when (data["type"]) {
                "activeStateChanged" -> {
                    val active = data["isActive"] as? Boolean ?: false
                    toggleBtn.post {
                        toggleBtn.text = if (active) "OFF" else "ON"
                    }
                }
                "profileChanged" -> {
                    val profileName = data["profileName"] as? String ?: "Unnamed"
                    profileText.post {
                        profileText.text = profileName
                        // Update notification too
                        val manager = getSystemService(NotificationManager::class.java)
                        manager.notify(1, createNotification(profileName))
                    }
                }
            }
        }

        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.WRAP_CONTENT,
            WindowManager.LayoutParams.WRAP_CONTENT,
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O)
                WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
            else
                WindowManager.LayoutParams.TYPE_PHONE,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE,
            PixelFormat.TRANSLUCENT
        ).apply {
            gravity = Gravity.TOP or Gravity.START
            x = prefs.getInt("hud_x", 100)
            y = prefs.getInt("hud_y", 100)
        }

        windowManager.addView(hudView, params)

        hudView.setOnTouchListener(object : View.OnTouchListener {
            private var initialX: Int = 0
            private var initialY: Int = 0
            private var initialTouchX: Float = 0f
            private var initialTouchY: Float = 0f

            override fun onTouch(v: View, event: MotionEvent): Boolean {
                when (event.action) {
                    MotionEvent.ACTION_DOWN -> {
                        initialX = params.x
                        initialY = params.y
                        initialTouchX = event.rawX
                        initialTouchY = event.rawY
                        return true
                    }
                    MotionEvent.ACTION_MOVE -> {
                        params.x = initialX + (event.rawX - initialTouchX).toInt()
                        params.y = initialY + (event.rawY - initialTouchY).toInt()
                        windowManager.updateViewLayout(hudView, params)
                        return true
                    }
                    MotionEvent.ACTION_UP -> {
                        prefs.edit().putInt("hud_x", params.x).putInt("hud_y", params.y).apply()
                        return true
                    }
                }
                return false
            }
        })
    }

    private fun toggleExpand() {
        isExpanded = !isExpanded
        controlLayout.visibility = if (isExpanded) View.VISIBLE else View.GONE
        expandBtn.text = if (isExpanded) "X" else "O"
    }

    override fun onConfigurationChanged(newConfig: android.content.res.Configuration) {
        super.onConfigurationChanged(newConfig)
        // Adjust HUD position if it's out of bounds after rotation
        if (::hudView.isInitialized) {
            val params = hudView.layoutParams as WindowManager.LayoutParams
            val displayMetrics = resources.displayMetrics
            if (params.x + hudView.width > displayMetrics.widthPixels) {
                params.x = displayMetrics.widthPixels - hudView.width
            }
            if (params.y + hudView.height > displayMetrics.heightPixels) {
                params.y = displayMetrics.heightPixels - hudView.height
            }
            windowManager.updateViewLayout(hudView, params)
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onDestroy() {
        super.onDestroy()
        handler.removeCallbacks(pollRunnable)
        instance = null
        if (::hudView.isInitialized) {
            windowManager.removeView(hudView)
        }
    }
}
