
package com.example.decora

import com.google.ar.core.ArCoreApk
import com.google.ar.core.exceptions.UnavailableDeviceNotCompatibleException
import com.google.ar.core.exceptions.UnavailableUserDeclinedInstallationException

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    private val CHANNEL = "com.example.ar/arcore"

    private var pendingResult: MethodChannel.Result? = null
    private var installRequestPending = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL
        ).setMethodCallHandler { call, result ->

            when (call.method) {
                "checkAndRequestInstall" -> {
                    checkAndRequestInstall(result)
                }

                else -> {
                    result.notImplemented()
                }
            }
        }
    }

    private fun checkAndRequestInstall(result: MethodChannel.Result) {

        if (pendingResult != null) {
            result.error(
                "INSTALL_IN_PROGRESS",
                "ARCore installation is already in progress",
                null
            )
            return
        }

        try {
            ArCoreApk.getInstance().checkAvailabilityAsync(this) { availability ->

                when (availability) {

                    ArCoreApk.Availability.UNSUPPORTED_DEVICE_NOT_CAPABLE -> {
                        result.success("unsupported")
                    }

                    ArCoreApk.Availability.SUPPORTED_INSTALLED,
                    ArCoreApk.Availability.SUPPORTED_NOT_INSTALLED,
                    ArCoreApk.Availability.SUPPORTED_APK_TOO_OLD -> {
                        requestInstallation(result, true)
                    }

                    else -> {
                        result.success("error")
                    }
                }
            }

        } catch (e: Exception) {
            result.success("error")
        }
    }

    private fun requestInstallation(
        result: MethodChannel.Result,
        userRequestedInstall: Boolean
    ) {
        try {
            val installStatus = ArCoreApk.getInstance().requestInstall(
                this,
                userRequestedInstall
            )

            when (installStatus) {

                ArCoreApk.InstallStatus.INSTALLED -> {
                    pendingResult = null
                    installRequestPending = false
                    result.success("installed")
                }

                ArCoreApk.InstallStatus.INSTALL_REQUESTED -> {
                    pendingResult = result
                    installRequestPending = true
                }
            }

        } catch (e: UnavailableDeviceNotCompatibleException) {
            pendingResult = null
            installRequestPending = false
            result.success("unsupported")

        } catch (e: UnavailableUserDeclinedInstallationException) {
            pendingResult = null
            installRequestPending = false
            result.success("declined")

        } catch (e: Exception) {
            pendingResult = null
            installRequestPending = false
            result.success("error")
        }
    }

    override fun onResume() {
        super.onResume()

        if (installRequestPending) {
            installRequestPending = false

            val result = pendingResult ?: return

            requestInstallation(result, false)
        }
    }
}
