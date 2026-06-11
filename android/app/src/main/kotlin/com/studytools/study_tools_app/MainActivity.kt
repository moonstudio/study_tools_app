package com.studytools.study_tools_app

import android.content.ClipData
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.content.pm.PackageManager
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private val channelName = "study_tools_app/email_sender"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            channelName,
        ).setMethodCallHandler { call, result ->
            if (call.method != "shareFile") {
                result.notImplemented()
                return@setMethodCallHandler
            }

            val subject = call.argument<String>("subject")
            val body = call.argument<String>("body")
            val attachmentPath = call.argument<String>("attachmentPath")
            val attachmentName = call.argument<String>("attachmentName")

            if (attachmentPath.isNullOrBlank()) {
                result.error("invalid_args", "Missing attachmentPath", null)
                return@setMethodCallHandler
            }

            val file = File(attachmentPath)
            if (!file.exists()) {
                result.error("missing_file", "Attachment file does not exist", null)
                return@setMethodCallHandler
            }

            val authority = "${applicationContext.packageName}.fileprovider"
            val uri: Uri = FileProvider.getUriForFile(
                applicationContext,
                authority,
                file,
            )

            val intent = Intent(Intent.ACTION_SEND).apply {
                type = "application/pdf"
                putExtra(Intent.EXTRA_SUBJECT, subject ?: "")
                putExtra(Intent.EXTRA_TEXT, body ?: "")
                putExtra(Intent.EXTRA_STREAM, uri)
                clipData = ClipData.newRawUri(attachmentName ?: "attachment", uri)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                if (!attachmentName.isNullOrBlank()) {
                    putExtra(Intent.EXTRA_TITLE, attachmentName)
                }
            }

            val chooser = Intent.createChooser(intent, "鍙戦€侀敊棰橀泦").apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }

            val activities =
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    packageManager.queryIntentActivities(
                        intent,
                        PackageManager.ResolveInfoFlags.of(0),
                    )
                } else {
                    @Suppress("DEPRECATION")
                    packageManager.queryIntentActivities(intent, 0)
                }

            if (activities.isEmpty()) {
                result.error("no_share_app", "No available app to share file", null)
                return@setMethodCallHandler
            }

            for (resolveInfo in activities) {
                val packageName = resolveInfo.activityInfo.packageName
                grantUriPermission(
                    packageName,
                    uri,
                    Intent.FLAG_GRANT_READ_URI_PERMISSION,
                )
            }

            try {
                startActivity(chooser)
                result.success(true)
            } catch (error: Exception) {
                result.error(
                    "share_failed",
                    error.message ?: "Failed to open share panel",
                    null,
                )
            }
        }
    }
}

