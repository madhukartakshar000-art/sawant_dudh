package com.example.sawant_dairy

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.drawable.BitmapDrawable
import android.graphics.drawable.Drawable
import android.util.Base64
import java.io.ByteArrayOutputStream
import android.content.Intent
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "sawant_dairy/upi"
    private val UPI_REQUEST_CODE = 123
    private var pendingResult: MethodChannel.Result? = null

    private fun getBase64Icon(drawable: Drawable): String {
        val bitmap: Bitmap = if (drawable is BitmapDrawable) {
            drawable.bitmap
        } else {
            val bmp = Bitmap.createBitmap(
                drawable.intrinsicWidth.coerceAtLeast(1),
                drawable.intrinsicHeight.coerceAtLeast(1),
                Bitmap.Config.ARGB_8888
            )
            val canvas = Canvas(bmp)
            drawable.setBounds(0, 0, canvas.width, canvas.height)
            drawable.draw(canvas)
            bmp
        }

        val outputStream = ByteArrayOutputStream()
        bitmap.compress(Bitmap.CompressFormat.PNG, 100, outputStream)
        val byteArray = outputStream.toByteArray()
        return Base64.encodeToString(byteArray, Base64.NO_WRAP)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "startTransaction") {
                val receiverUpiId = call.argument<String>("receiverUpiId")
                val receiverName = call.argument<String>("receiverName")
                val transactionRefId = call.argument<String>("transactionRefId")
                val transactionNote = call.argument<String>("transactionNote")
                val amount = call.argument<String>("amount")
                val appPackage = call.argument<String>("appPackage")

                // Validate required parameters
                if (receiverUpiId.isNullOrBlank() || receiverName.isNullOrBlank() || amount.isNullOrBlank()) {
                    result.error("INVALID_PARAMS", "Missing required parameters", mapOf(
                        "upiId" to (receiverUpiId ?: "null"),
                        "name" to (receiverName ?: "null"),
                        "amount" to (amount ?: "null")
                    ))
                    return@setMethodCallHandler
                }

                // Properly encode all UPI parameters
                val encodedUpiId = Uri.encode(receiverUpiId)
                val encodedName = Uri.encode(receiverName)
                val encodedRef = transactionRefId ?: ""
                val note = if (transactionNote.isNullOrBlank()) encodedRef else "$transactionNote $encodedRef"
                val encodedNote = Uri.encode(note)
                
                // 'tr' (transaction reference) is REQUIRED for merchant (P2M) VPAs such as
                // PhonePe 'Q...@ybl' or Paytm merchant IDs. Without it, UPI apps reject the
                // payment with "unable to make this payment at the moment". (It was previously
                // dropped because it tripped limits on PERSONAL P2P IDs — but we now collect
                // into a merchant VPA, where it is mandatory.)
                val uriString = "upi://pay?pa=$encodedUpiId&pn=$encodedName&tn=$encodedNote&am=$amount&cu=INR&tr=$encodedRef"
                
                android.util.Log.d("UPI_TRANSACTION", "URI: $uriString")
                
                val uri = Uri.parse(uriString)

                val intent = Intent(Intent.ACTION_VIEW)
                intent.data = uri
                if (!appPackage.isNullOrBlank()) {
                    intent.setPackage(appPackage)
                }

                try {
                    this.pendingResult = result
                    if (appPackage.isNullOrBlank()) {
                        // No specific app — show system chooser so any installed UPI app can handle it
                        val chooserIntent = Intent.createChooser(intent, "Pay with UPI")
                        startActivityForResult(chooserIntent, UPI_REQUEST_CODE)
                    } else {
                        startActivityForResult(intent, UPI_REQUEST_CODE)
                    }
                } catch (e: Exception) {
                    android.util.Log.e("UPI_ERROR", "Exception: ${e.message}")
                    result.error("APP_NOT_FOUND", "No UPI app found on this device: ${e.message}", null)
                    this.pendingResult = null
                }
            } else if (call.method == "getInstalledUpiApps") {
                val intent = Intent(Intent.ACTION_VIEW)
                intent.data = Uri.parse("upi://pay?pa=test@oksbi&pn=Test&am=1.00&cu=INR")
                val pm = context.packageManager
                val resolveInfoList = pm.queryIntentActivities(intent, 0)
                
                val apps = mutableListOf<Map<String, String>>()
                for (resolveInfo in resolveInfoList) {
                    val packageName = resolveInfo.activityInfo.packageName
                    val name = resolveInfo.loadLabel(pm).toString()
                    var iconBase64 = ""
                    try {
                        val icon = resolveInfo.loadIcon(pm)
                        iconBase64 = getBase64Icon(icon)
                    } catch (e: Exception) {
                        e.printStackTrace()
                    }
                    apps.add(mapOf("packageName" to packageName, "name" to name, "icon" to iconBase64))
                }
                result.success(apps)
            } else {
                result.notImplemented()
            }
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == UPI_REQUEST_CODE) {
            if (pendingResult != null) {
                if (data != null) {
                    // Try multiple possible response key names
                    val response = data.getStringExtra("response") 
                        ?: data.getStringExtra("data")
                        ?: data.getStringExtra("result")
                        ?: ""
                    
                    if (response.isNotEmpty()) {
                        val responseMap = parseUpiResponse(response)
                        pendingResult?.success(responseMap)
                    } else {
                        // Log all extras to understand what's being returned
                        val debugMap = mutableMapOf<String, String>()
                        data.extras?.keySet()?.forEach { key ->
                            debugMap[key] = data.extras?.get(key)?.toString() ?: "null"
                        }
                        pendingResult?.success(mapOf(
                            "status" to "FAILURE",
                            "message" to "Empty response received",
                            "debug" to debugMap.toString()
                        ))
                    }
                } else {
                    pendingResult?.success(mapOf(
                        "status" to "CANCELLED",
                        "message" to "Transaction cancelled or app closed"
                    ))
                }
                pendingResult = null
            }
        }
    }

    private fun parseUpiResponse(response: String): Map<String, String> {
        val map = mutableMapOf<String, String>()
        val parts = response.split("&")
        for (part in parts) {
            val keyValue = part.split("=")
            if (keyValue.size == 2) {
                map[keyValue[0].lowercase()] = keyValue[1]
            }
        }
        val status = map["status"]?.lowercase()
        val mappedStatus = when (status) {
            "success" -> "SUCCESS"
            "submitted" -> "SUBMITTED"
            else -> "FAILED"
        }
        map["status"] = mappedStatus
        return map
    }
}
