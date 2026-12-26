package com.nocheconfy.glaux

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

/** Las pantallas que pide Elysium al tocar un widget (Elysium.kt), sin Android:  android> .\gradlew :app:testDebugUnitTest */
class ElysiumTest {
    @Test
    fun pantallasConocidas() {
        assertEquals("hoy", Elysium.ruta("hoy", null))
        assertEquals("horario", Elysium.ruta("horario", null))
        assertEquals("tareas", Elysium.ruta("tareas", null))
        assertEquals("nuevaTarea", Elysium.ruta("tarea_nueva", null))
        assertEquals("examenes", Elysium.ruta("examenes", null))
        assertEquals("pomodoro", Elysium.ruta("pomodoro", null))
    }

    @Test
    fun botonesDelPomodoro() {
        assertEquals("pomodoro?accion=empezar", Elysium.ruta("pomodoro", "pomodoro_empezar"))
        assertEquals("pomodoro?accion=pausar", Elysium.ruta("pomodoro", "pomodoro_pausar"))
        assertEquals("pomodoro?accion=parar", Elysium.ruta("pomodoro", "pomodoro_parar"))
        // Una orden que no es del Pomodoro: solo se abre el Pomodoro.
        assertEquals("pomodoro", Elysium.ruta("pomodoro", "tarea_hecha"))
    }

    @Test
    fun loDesconocidoAbreNormal() {
        assertNull(Elysium.ruta(null, null))
        assertNull(Elysium.ruta("", null))
        assertNull(Elysium.ruta("reproductor", null))
        assertNull(Elysium.ruta("HOY", null))
    }
}
