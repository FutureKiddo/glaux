package com.nocheconfy.glaux

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

/** Adónde van los hábitos (AppDeHabitos.kt), sin Android:  android> .\gradlew :app:testDebugUnitTest */
class AppDeHabitosTest {
    private fun conInstaladas(vararg paquetes: String) =
        AppDeHabitos.elegir { it.paquete in paquetes }

    @Test
    fun primeroEthia() {
        val d = conInstaladas("com.nocheconfy.ethia", "com.nocheconfy.kosmia")
        assertEquals("com.nocheconfy.ethia", d?.paquete)
        assertEquals("com.nocheconfy.ethia.TRAER", d?.accion)
    }

    @Test
    fun siNoEstaEthiaLaKosmiaDeAntes() {
        val d = conInstaladas("com.nocheconfy.kosmia")
        assertEquals("com.nocheconfy.kosmia", d?.paquete)
        assertEquals("com.nocheconfy.kosmia.TRAER", d?.accion)
    }

    @Test
    fun sinNingunaNada() {
        assertNull(conInstaladas())
        assertNull(conInstaladas("com.nocheconfy.nemeus"))
    }
}
