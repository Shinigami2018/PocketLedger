package dev.pocketledger.pocket_ledger

import android.net.Uri
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "pocketledger/ocr")
            .setMethodCallHandler { call, reply ->
                if (call.method != "read") {
                    reply.notImplemented()
                    return@setMethodCallHandler
                }
                val file = File(call.arguments as String)
                Thread {
                    try {
                        val image = InputImage.fromFilePath(applicationContext, Uri.fromFile(file))
                        val reader = TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)
                        reader.process(image).addOnCompleteListener { task ->
                            reader.close()
                            if (task.isSuccessful) {
                                val lines = task.result.textBlocks.flatMap { it.lines }
                                reply.success(lines.map { line ->
                                    val box = line.boundingBox
                                    mapOf("text" to line.text, "confidence" to line.confidence,
                                        "x" to box?.left, "y" to box?.centerY(), "height" to box?.height())
                                })
                            } else {
                                reply.error("ocr", "Unable to read slip", null)
                            }
                        }
                    } catch (_: Exception) {
                        runOnUiThread { reply.error("image", "Unable to open image", null) }
                    }
                }.start()
            }
    }
}
