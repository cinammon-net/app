package net.cinammon.cinammon

import android.content.ComponentName
import android.content.pm.PackageManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    /** Icono de temporada pendiente: se pone al salir de la app (onStop), porque con ella abierta Android puede cerrarla. */
    private var icono: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "cinammon/icono").setMethodCallHandler { call, result ->
            if (call.method == "movil") {
                icono = call.arguments as? String
                result.success(null)
            } else {
                result.notImplemented()
            }
        }
    }

    override fun onStop() {
        super.onStop()
        val key = icono ?: return
        icono = null
        try {
            ponIcono(key)
        } catch (_: Exception) {
            // se queda el que había
        }
    }

    /** Cada icono es un <activity-alias> .Icono_<temporada> del manifiesto. Primero se enciende el nuevo: nunca hay cero. */
    private fun ponIcono(key: String) {
        val pm = packageManager
        val prefijo = "net.cinammon.cinammon.Icono_"
        @Suppress("DEPRECATION")
        val todos = pm.getPackageInfo(packageName, PackageManager.GET_ACTIVITIES or PackageManager.MATCH_DISABLED_COMPONENTS)
            .activities.orEmpty().filter { it.name.startsWith(prefijo) }
        val nuevo = todos.firstOrNull { it.name == prefijo + key } ?: return
        fun encendido(nombre: String, deFabrica: Boolean) = when (pm.getComponentEnabledSetting(ComponentName(packageName, nombre))) {
            PackageManager.COMPONENT_ENABLED_STATE_ENABLED -> true
            PackageManager.COMPONENT_ENABLED_STATE_DEFAULT -> deFabrica
            else -> false
        }
        if (!encendido(nuevo.name, nuevo.enabled)) {
            pm.setComponentEnabledSetting(ComponentName(packageName, nuevo.name), PackageManager.COMPONENT_ENABLED_STATE_ENABLED, PackageManager.DONT_KILL_APP)
        }
        for (a in todos) {
            if (a.name != nuevo.name && encendido(a.name, a.enabled)) {
                pm.setComponentEnabledSetting(ComponentName(packageName, a.name), PackageManager.COMPONENT_ENABLED_STATE_DISABLED, PackageManager.DONT_KILL_APP)
            }
        }
    }
}
