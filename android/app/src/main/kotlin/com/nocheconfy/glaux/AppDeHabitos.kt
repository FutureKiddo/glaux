package com.nocheconfy.glaux

/**
 * La app de hábitos de la familia, adonde Glaux lleva sus hábitos (MainActivity, "llevarAEthia").
 * Ethia y, si no está, Kosmia: la misma app con su nombre y su paquete de antes. Cada una recibe
 * los hábitos con su propia acción.
 */
object AppDeHabitos {
    data class Destino(val paquete: String, val accion: String)

    val destinos = listOf(
        Destino("com.nocheconfy.ethia", "com.nocheconfy.ethia.TRAER"),
        Destino("com.nocheconfy.kosmia", "com.nocheconfy.kosmia.TRAER"),
    )

    /** El primero de [destinos] que cumple [vale] (que está instalado, o que recibe los hábitos), o null. */
    fun elegir(vale: (Destino) -> Boolean): Destino? = destinos.firstOrNull(vale)
}
