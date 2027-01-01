import glob, os, re
main = glob.glob('android/app/src/main/**/MainActivity.kt', recursive=True)[0]
s = open(main, encoding='utf-8').read()
pkg = s.split('\n', 1)[0].strip()
cases = '''"startKeepAlive" -> { val i = android.content.Intent(this, KeepAliveService::class.java); if (android.os.Build.VERSION.SDK_INT >= 26) startForegroundService(i) else startService(i); result.success(true) }
"stopKeepAlive" -> { stopService(android.content.Intent(this, KeepAliveService::class.java)); result.success(true) }
'''
assert '"isTv"' in s
open(main, 'w', encoding='utf-8').write(s.replace('"isTv"', cases + '"isTv"', 1))
open(os.path.join(os.path.dirname(main), 'KeepAliveService.kt'), 'w', encoding='utf-8').write(pkg + '''

import android.app.*
import android.content.Intent
import android.net.wifi.WifiManager
import android.os.*

class KeepAliveService : Service() {
    private var wake: PowerManager.WakeLock? = null
    private var wifi: WifiManager.WifiLock? = null
    override fun onBind(i: Intent?): IBinder? = null
    override fun onCreate() {
        super.onCreate()
        if (Build.VERSION.SDK_INT >= 26) getSystemService(NotificationManager::class.java)
            .createNotificationChannel(NotificationChannel("dl", "التنزيلات", NotificationManager.IMPORTANCE_LOW))
        val b = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(this, "dl") else Notification.Builder(this)
        startForeground(77, b.setContentTitle("جاري التنزيل").setSmallIcon(android.R.drawable.stat_sys_download).setOngoing(true).build())
        wake = (getSystemService(POWER_SERVICE) as PowerManager).newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "tc:dl").apply { acquire(6 * 60 * 60 * 1000L) }
        wifi = (applicationContext.getSystemService(WIFI_SERVICE) as WifiManager).createWifiLock(WifiManager.WIFI_MODE_FULL_HIGH_PERF, "tc:dl").apply { acquire() }
    }
    override fun onDestroy() {
        wake?.let { if (it.isHeld) it.release() }
        wifi?.let { if (it.isHeld) it.release() }
        super.onDestroy()
    }
}
''')
m = 'android/app/src/main/AndroidManifest.xml'
x = open(m, encoding='utf-8').read()
perms = ''.join(f'<uses-permission android:name="android.permission.{p}"/>\n    ' for p in ['FOREGROUND_SERVICE', 'FOREGROUND_SERVICE_DATA_SYNC', 'WAKE_LOCK', 'INTERNET', 'ACCESS_WIFI_STATE'])
x = x.replace('<application', perms + '<application', 1)
x = x.replace('</application>', '    <service android:name=".KeepAliveService" android:exported="false" android:foregroundServiceType="dataSync"/>\n    </application>', 1)
open(m, 'w', encoding='utf-8').write(x)
