import com.android.build.api.instrumentation.AsmClassVisitorFactory
import com.android.build.api.instrumentation.ClassContext
import com.android.build.api.instrumentation.ClassData
import com.android.build.api.instrumentation.InstrumentationParameters
import com.android.build.api.instrumentation.InstrumentationScope
import java.security.KeyStore
import java.security.MessageDigest
import java.util.Properties
import org.objectweb.asm.ClassVisitor
import org.objectweb.asm.MethodVisitor
import org.objectweb.asm.Opcodes

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Flutter has separate clipboard calls for its toolbar and Android input connection.
abstract class FlutterPlatformVisitor : AsmClassVisitorFactory<InstrumentationParameters.None> {
    override fun isInstrumentable(classData: ClassData): Boolean =
        classData.className == "io.flutter.embedding.engine.FlutterEngine" ||
            classData.className == "io.flutter.embedding.android.FlutterActivity" ||
            classData.className == "io.flutter.plugin.platform.PlatformPlugin" ||
            classData.className == "io.flutter.plugin.editing.InputConnectionAdaptor"

    override fun createClassVisitor(classContext: ClassContext, nextClassVisitor: ClassVisitor): ClassVisitor =
        object : ClassVisitor(Opcodes.ASM9, nextClassVisitor) {
            override fun visitMethod(
                access: Int, name: String, descriptor: String, signature: String?, exceptions: Array<out String>?,
            ): MethodVisitor {
                val downstream = super.visitMethod(access, name, descriptor, signature, exceptions)
                return object : MethodVisitor(Opcodes.ASM9, downstream) {
                    override fun visitMethodInsn(
                        opcode: Int, owner: String, name: String, descriptor: String, isInterface: Boolean,
                    ) {
                        // Flutter's optional auto-registration path normally looks up
                        // registerWith by name. Use the same typed call as MainActivity.
                        if (opcode == Opcodes.INVOKESTATIC &&
                            owner == "io/flutter/embedding/engine/plugins/util/GeneratedPluginRegister" &&
                            name == "registerGeneratedPlugins"
                        ) {
                            check(descriptor == "(Lio/flutter/embedding/engine/FlutterEngine;)V")
                            super.visitMethodInsn(
                                opcode, "com/akosnemes/checklistapp/ChecklistPlugins",
                                "register", descriptor, false,
                            )
                        } else if (opcode == Opcodes.INVOKEVIRTUAL && owner == "android/content/ClipboardManager") {
                            check(
                                name + descriptor in setOf(
                                    "setPrimaryClip(Landroid/content/ClipData;)V",
                                    "getPrimaryClip()Landroid/content/ClipData;",
                                    "hasPrimaryClip()Z",
                                    "getPrimaryClipDescription()Landroid/content/ClipDescription;",
                                ),
                            ) { "Review Flutter's new clipboard call: $name$descriptor" }
                            super.visitMethodInsn(
                                Opcodes.INVOKESTATIC,
                                "com/akosnemes/checklistapp/PrivateClipboard",
                                name,
                                "(Landroid/content/ClipboardManager;" + descriptor.drop(1),
                                false,
                            )
                        } else {
                            super.visitMethodInsn(opcode, owner, name, descriptor, isInterface)
                        }
                    }
                }
            }
        }
}

androidComponents {
    onVariants { variant ->
        variant.instrumentation.transformClassesWith(
            FlutterPlatformVisitor::class.java,
            InstrumentationScope.ALL,
        ) {}
    }
}

val sideloadRelease = providers.environmentVariable("CHECKLIST_SIDELOAD_RELEASE").orNull == "true"
val uploadSigningFile = rootProject.file("key.properties")
val uploadSigning = Properties().apply {
    if (!sideloadRelease && uploadSigningFile.isFile) {
        uploadSigningFile.inputStream().use { load(it) }
    }
}

fun uploadSigningValue(name: String): String =
    requireNotNull(uploadSigning.getProperty(name)?.takeIf { it.isNotBlank() }) {
        "Set $name in android/key.properties to sign the Play release."
    }

val generatedIconResDir = layout.buildDirectory.dir("generated/checklistIcon/res").get().asFile
val prepareChecklistIcon by tasks.registering(Copy::class) {
    into(generatedIconResDir)
    from(rootProject.file("../Checklist_app_icon_safe.png")) {
        into("mipmap-nodpi")
        rename { "checklist_logo.png" }
    }
    from(rootProject.file("../Checklist_app_icon_safe.png")) {
        into("drawable-nodpi")
        rename { "checklist_logo_foreground.png" }
    }
}

android {
    namespace = "com.akosnemes.checklistapp"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.akosnemes.checklistapp"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = 26
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName.replace(Regex("-beta$"), "b").replace(Regex("-alpha$"), "a")
    }

    signingConfigs {
        if (sideloadRelease) {
            create("sideload") {
                val home = File(System.getProperty("user.home"))
                val store = home.resolve(".local/share/checklist-signing/sideload.p12")
                val passFile = home.resolve(".config/checklist-signing/sideload.pass")
                check(store.isFile && passFile.isFile) {
                    "Restore the CHECKLIST sideload keystore and password before building."
                }
                val password = passFile.readText().trim()
                val alias = "checklist-sideload"
                val keys = KeyStore.getInstance("PKCS12")
                store.inputStream().use { keys.load(it, password.toCharArray()) }
                check(keys.isKeyEntry(alias)) { "Missing CHECKLIST sideload key." }
                val fingerprint = MessageDigest.getInstance("SHA-256")
                    .digest(keys.getCertificate(alias).encoded)
                    .joinToString("") { "%02x".format(it) }
                check(fingerprint == "1791f917bbf27c34a751d74e7f3b197a9e4e8ca91b57efd63302274deb7ab78e") {
                    "Sideload certificate does not match installed CHECKLIST releases."
                }
                storeFile = store
                storeType = "PKCS12"
                storePassword = password
                keyAlias = alias
                keyPassword = password
            }
        }
        if (!sideloadRelease && uploadSigningFile.isFile) {
            create("playUpload") {
                storeFile = rootProject.file(uploadSigningValue("storeFile"))
                storePassword = uploadSigningValue("storePassword")
                keyAlias = uploadSigningValue("keyAlias")
                keyPassword = uploadSigningValue("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            isDebuggable = false
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
            signingConfig = if (sideloadRelease) {
                signingConfigs.getByName("sideload")
            } else {
                signingConfigs.findByName("playUpload")
            }
        }
    }

    sourceSets {
        getByName("main").res.srcDir(generatedIconResDir)
        if (!sideloadRelease) {
            getByName("release").manifest.srcFile("src/play/AndroidManifest.xml")
        }
    }
}

tasks.matching { it.name == "signReleaseBundle" }.configureEach {
    doFirst {
        check(!sideloadRelease) {
            "Unset CHECKLIST_SIDELOAD_RELEASE to build a Play release bundle."
        }
    }
}

dependencies {
    testImplementation("junit:junit:4.13.2")
    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-android:1.9.0")
    implementation("androidx.core:core-ktx:1.15.0")
}

tasks.named("preBuild").configure {
    dependsOn(prepareChecklistIcon)
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
