package com.akosnemes.checklistapp

import com.github.dart_lang.jni.JniPlugin
import com.github.dart_lang.jni_flutter.JniFlutterPlugin
import dev.fluttercommunity.plus.sensors.SensorsPlugin
import io.flutter.embedding.engine.FlutterEngine

// The Android document bridge handles file selection, so no third-party
// picker needs to be attached to an activity or receive its results.
internal object ChecklistPlugins {
    @JvmStatic fun register(engine: FlutterEngine) {
        with(engine.plugins) {
            if (!has(JniPlugin::class.java)) add(JniPlugin())
            if (!has(JniFlutterPlugin::class.java)) add(JniFlutterPlugin())
            if (!has(SensorsPlugin::class.java)) add(SensorsPlugin())
        }
    }
}
