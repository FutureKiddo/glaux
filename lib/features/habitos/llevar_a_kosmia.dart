// Llevar tus hábitos a Kosmia (la app de hábitos): un JSON que Kosmia importa tal cual
// (Kosmia › Traer y llevar › Importar). Conserva los ids, así que llevarlo dos veces no duplica nada,
// y lo que marque el launcher por id sigue encontrando el hábito.
import 'dart:convert';

import 'modelos.dart';

const formatoKosmia = 'glaux.habitos';

String _fecha(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// `{"formato":"glaux.habitos","version":1,"habitos":[…],"registros":[{habito,fecha}]}`.
Map<String, Object?> habitosParaKosmia(List<Habito> habitos) => {
  'formato': formatoKosmia,
  'version': 1,
  'habitos': [
    for (final (i, h) in habitos.indexed)
      {
        'id': h.id,
        'nombre': h.nombre,
        'icono': h.icono,
        'dias': (h.dias.toList()..sort()),
        'hora': h.hora,
        'aviso': h.aviso && h.hora != null,
        'orden': i,
      },
  ],
  'registros': [
    for (final h in habitos)
      for (final d in (h.hechos.toList()..sort())) {'habito': h.id, 'fecha': _fecha(d)},
  ],
};

String textoParaKosmia(List<Habito> habitos) => const JsonEncoder.withIndent('  ').convert(habitosParaKosmia(habitos));
