package com.voidstudio.tempmail

import android.Manifest
import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import android.view.WindowManager
import androidx.core.app.NotificationCompat
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    private var permissionReply: MethodChannel.Result? = null
    private var saveReply: MethodChannel.Result? = null
    private var pendingBytes: ByteArray? = null
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
    }
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "voidstudio/tempmail").setMethodCallHandler { call, result ->
            when (call.method) {
                "notificationPermission" -> {
                    if (Build.VERSION.SDK_INT < 33 || checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED) result.success(true)
                    else if (permissionReply != null) result.success(false)
                    else { permissionReply = result; requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 501) }
                }
                "widgetStatus" -> {
                    MailWidget.updateStatus(this, call.argument<String>("status") ?: "unknown", (call.argument<Number>("checked") ?: 0).toLong())
                    result.success(true)
                }
                "notify" -> {
                    if (Build.VERSION.SDK_INT >= 33 && checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) { result.success(false); return@setMethodCallHandler }
                    val vibrate = call.argument<Boolean>("vibrate") == true
                    val expiry = call.argument<String>("kind") == "expiry"
                    val id = (if (expiry) "expiry" else "mail") + (if (vibrate) "_vibrate" else "_silent")
                    val manager = getSystemService(NotificationManager::class.java)
                    if (Build.VERSION.SDK_INT >= 26) manager.createNotificationChannel(NotificationChannel(id, if (expiry) "Mailbox expiry" else "New mail", NotificationManager.IMPORTANCE_DEFAULT).apply { enableVibration(vibrate) })
                    val launch = packageManager.getLaunchIntentForPackage(packageName)
                    val builder = NotificationCompat.Builder(this,id).setSmallIcon(android.R.drawable.ic_dialog_email).setContentTitle("Void Temp Mail").setContentText(if (expiry) getString(R.string.void_expiry_alert) else "New mail received").setVisibility(NotificationCompat.VISIBILITY_SECRET).setAutoCancel(true)
                    if (launch != null) builder.setContentIntent(android.app.PendingIntent.getActivity(this, 0, launch, android.app.PendingIntent.FLAG_IMMUTABLE or android.app.PendingIntent.FLAG_UPDATE_CURRENT))
                    if (vibrate) builder.setVibrate(longArrayOf(0, 180))
                    manager.notify(if (expiry) 103 else 102, builder.build()); result.success(true)
                }
                "saveAttachment" -> {
                    val bytes = call.argument<ByteArray>("bytes")
                    if (bytes == null || bytes.size > 10_000_000 || saveReply != null) { result.success(false); return@setMethodCallHandler }
                    val name = (call.argument<String>("name") ?: "attachment").replace(Regex("[^a-zA-Z0-9._ -]"), "_").take(120).ifBlank { "attachment" }
                    pendingBytes = bytes; saveReply = result
                    try { startActivityForResult(Intent(Intent.ACTION_CREATE_DOCUMENT).apply { addCategory(Intent.CATEGORY_OPENABLE); type = "application/octet-stream"; putExtra(Intent.EXTRA_TITLE,name) },502) }
                    catch (e: Exception) { pendingBytes=null; saveReply=null; result.success(false) }
                }
                else -> result.notImplemented()
            }
        }
    }
    override fun onRequestPermissionsResult(requestCode:Int, permissions:Array<out String>, grantResults:IntArray) {
        super.onRequestPermissionsResult(requestCode,permissions,grantResults)
        if (requestCode==501) { permissionReply?.success(grantResults.firstOrNull()==PackageManager.PERMISSION_GRANTED); permissionReply=null }
    }
    override fun onActivityResult(requestCode:Int,resultCode:Int,data:Intent?) {
        super.onActivityResult(requestCode,resultCode,data)
        if(requestCode!=502)return
        val bytes=pendingBytes; val reply=saveReply; pendingBytes=null;saveReply=null
        val uri=data?.data
        if(resultCode!=RESULT_OK||uri==null||bytes==null){reply?.success(false);return}
        Thread { val ok=try { val stream=contentResolver.openOutputStream(uri); if(stream==null) false else {stream.use{it.write(bytes)};true} } catch(e:Exception){false}; runOnUiThread {reply?.success(ok)} }.start()
    }
}
