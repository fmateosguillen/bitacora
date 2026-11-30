package es.bitacora.bitacora

import android.app.NotificationChannel
import android.app.NotificationChannelGroup
import android.app.NotificationManager
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        crearCanales()
    }

    /**
     * Un canal por tipo de aviso. Así cada persona puede apagar o silenciar
     * cada tipo desde los ajustes de Android. Los nombres deben coincidir con
     * los «channel_id» de robot/avisar_push.py.
     */
    private fun crearCanales() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val nm = getSystemService(NotificationManager::class.java) ?: return
        nm.createNotificationChannelGroup(NotificationChannelGroup("politica", "Actualidad política"))
        val alta = NotificationManager.IMPORTANCE_HIGH
        val normal = NotificationManager.IMPORTANCE_DEFAULT
        val canales = listOf(
            Triple("leyes", "Leyes y votaciones", "Leyes aprobadas y qué votó cada partido."),
            Triple("boe", "BOE", "Lo más importante del Boletín Oficial del Estado, explicado."),
            Triple("gobierno", "Gobierno y elecciones", "Investidura, Gobierno y resultados electorales."),
            Triple("promesas", "Promesas", "Cuando una promesa electoral avanza o se cumple."),
            Triple("partidos", "Noticias de partidos", "Noticias de los partidos que sigues."),
        )
        for ((id, nombre, texto) in canales) {
            val c = NotificationChannel(id, nombre, if (id == "partidos") normal else alta)
            c.description = texto
            c.group = "politica"
            nm.createNotificationChannel(c)
        }
        val app = NotificationChannel("app", "Avisos de la app", NotificationManager.IMPORTANCE_DEFAULT)
        app.description = "Pruebas y novedades de Bitácora."
        nm.createNotificationChannel(app)
    }
}
