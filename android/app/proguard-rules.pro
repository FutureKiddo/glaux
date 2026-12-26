# Reglas extra para R8 (la versión final).
#
# El lector de texto (ML Kit) solo lleva el alfabeto latino; el plugin nombra
# también los de chino, devanagari, japonés y coreano, que no están en la app.
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**

# Glance distingue cada tipo de widget por el nombre de su clase (updateAll,
# getGlanceIds). Si R8 junta las clases en una sola, «redibujar el del tiempo»
# pinta el tiempo en todos los widgets (le pasó a Tareas y Alarma en la 1.19.1).
-keep class * extends androidx.glance.appwidget.GlanceAppWidget
