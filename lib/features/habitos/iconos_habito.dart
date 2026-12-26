import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

/// Iconos que se pueden elegir para un hábito (se guarda la clave, no el icono).
const Map<String, IconData> iconosHabito = {
  'estudiar': Symbols.edit_note_rounded,
  'leer': Symbols.auto_stories_rounded,
  'agua': Symbols.water_drop_rounded,
  'deporte': Symbols.directions_run_rounded,
  'pasear': Symbols.directions_walk_rounded,
  'gimnasio': Symbols.fitness_center_rounded,
  'meditar': Symbols.self_improvement_rounded,
  'dormir': Symbols.bedtime_rounded,
  'comer': Symbols.restaurant_rounded,
  'fruta': Symbols.nutrition_rounded,
  'musica': Symbols.music_note_rounded,
  'idiomas': Symbols.translate_rounded,
  'desconectar': Symbols.phonelink_off_rounded,
  'ordenar': Symbols.cleaning_services_rounded,
  'diario': Symbols.history_edu_rounded,
  'medicina': Symbols.medication_rounded,
};

IconData iconoHabito(String clave) => iconosHabito[clave] ?? Symbols.check_circle_rounded;
