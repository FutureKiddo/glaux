package com.nocheconfy.glaux.widgets

import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.dp
import androidx.glance.ColorFilter
import androidx.glance.GlanceModifier
import androidx.glance.Image
import androidx.glance.ImageProvider
import androidx.glance.appwidget.LinearProgressIndicator
import androidx.glance.appwidget.cornerRadius
import androidx.glance.background
import androidx.glance.layout.Alignment
import androidx.glance.layout.Box
import androidx.glance.layout.Row
import androidx.glance.layout.Spacer
import androidx.glance.layout.fillMaxWidth
import androidx.glance.layout.height
import androidx.glance.layout.padding
import androidx.glance.layout.size
import androidx.glance.layout.width
import com.nocheconfy.glaux.R
import androidx.glance.text.Text
import androidx.glance.unit.ColorProvider

// Piezas comunes de los widgets, como las de las tarjetas de la app
// (lib/comunes/componentes.dart): etiqueta con icono, píldora, barra e icono tintado.

/** Esquinas de los widgets (las de las tarjetas grandes de la app). */
internal val RADIO_WIDGET = 28.dp

/**
 * Fondo de la tarjeta entera del widget: su color con las esquinas de la app o, con «Cristal y cromo»,
 * el cristal oscuro con filo de plata (un 9-patch que ya trae sus esquinas, de 30 dp porque One UI
 * recorta los widgets con unos 27 dp).
 */
internal fun GlanceModifier.fondoWidget(c: ColoresWidget, color: Int): GlanceModifier =
    if (c.cristal) background(ImageProvider(R.drawable.w_cristal))
    else background(Color(color)).cornerRadius(RADIO_WIDGET)

/** Icono de los de la app (res/drawable/ic_w_*), del color que se le pida. */
@Composable
internal fun IconoWidget(icono: Int, color: Int, tam: Int = 18, descripcion: String? = null) {
    Image(
        provider = ImageProvider(icono),
        contentDescription = descripcion,
        colorFilter = ColorFilter.tint(ColorProvider(Color(color))),
        modifier = GlanceModifier.size(tam.dp),
    )
}

/** "📅 Hoy": la etiqueta pequeña que encabeza las tarjetas de la app (EtiquetaTarjeta). */
@Composable
internal fun EtiquetaWidget(icono: Int, texto: String, color: Int) {
    Row(verticalAlignment = Alignment.CenterVertically) {
        IconoWidget(icono, color, tam = 16)
        Spacer(GlanceModifier.width(6.dp))
        Text(texto, style = estilo(color, 13, negrita = true), maxLines = 1)
    }
}

/** Píldora con texto ("Ahora", "8:30–14:30", "2 de 4"). */
@Composable
internal fun PildoraWidget(texto: String, fondo: Int, colorTexto: Int) {
    Box(
        modifier = GlanceModifier
            .background(Color(fondo))
            .cornerRadius(12.dp)
            .padding(horizontal = 10.dp, vertical = 3.dp),
    ) {
        Text(texto, style = estilo(colorTexto, 12, negrita = true), maxLines = 1)
    }
}

/** Barra de progreso (la de las tarjetas: hábitos hechos...). */
@Composable
internal fun BarraWidget(progreso: Float, color: Int, fondo: Int) {
    LinearProgressIndicator(
        progress = progreso.coerceIn(0f, 1f),
        modifier = GlanceModifier.fillMaxWidth().height(6.dp).cornerRadius(3.dp),
        color = ColorProvider(Color(color)),
        backgroundColor = ColorProvider(Color(fondo)),
    )
}

/** Punto de color de una asignatura. */
@Composable
internal fun PuntoWidget(color: Int, tam: Int = 10) {
    Box(GlanceModifier.size(tam.dp).background(Color(color)).cornerRadius((tam / 2).dp)) {}
}

/** Separación vertical de [alto] dp. */
@Composable
internal fun Hueco(alto: Int) = Spacer(GlanceModifier.height(alto.dp))
