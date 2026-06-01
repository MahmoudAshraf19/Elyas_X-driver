package com.elyas.driver
import io.flutter.embedding.android.FlutterFragmentActivity

import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import android.util.Log
import java.security.MessageDigest


class MainActivity : FlutterFragmentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        logSigningInfo()
    }

    private fun logSigningInfo() {
        try {
            val pm = packageManager
            val pkg = packageName

            val sha1List = mutableListOf<String>()
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                val info = pm.getPackageInfo(pkg, PackageManager.GET_SIGNING_CERTIFICATES)
                val signatures = info.signingInfo?.apkContentsSigners ?: return
                for (sig in signatures) {
                    sha1List.add(toSha1(sig.toByteArray()))
                }
            } else {
                @Suppress("DEPRECATION")
                val info = pm.getPackageInfo(pkg, PackageManager.GET_SIGNATURES)
                @Suppress("DEPRECATION")
                val signatures = info.signatures ?: return
                for (sig in signatures) {
                    sha1List.add(toSha1(sig.toByteArray()))
                }
            }

            Log.i("MAP_DEBUG", "PackageName=$pkg")
            Log.i("MAP_DEBUG", "SHA1=${sha1List.joinToString(",")}")
        } catch (e: Exception) {
            Log.e("MAP_DEBUG", "Failed to read signing info", e)
        }
    }

    private fun toSha1(bytes: ByteArray): String {
        val md = MessageDigest.getInstance("SHA1")
        val digest = md.digest(bytes)
        return digest.joinToString(":") { b -> "%02X".format(b) }
    }
}
