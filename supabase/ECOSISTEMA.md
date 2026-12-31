# Ecosistema de Glaux

La base de datos común (Supabase, el mismo proyecto que los grupos) que une
Glaux, Elysium, el bloqueador, el launcher, Nemeus y Jarvis. El esquema
está en `ecosistema.sql`.

Nombres nuevos (diciembre de 2026): las apps cambiaron de nombre y, desde el 26-12-2026, también
sus tipos y claves: Glaux (antes Lucero) es `glaux` con claves `glaux.*`, Elysium del PC (antes
Cristal) es `elysium` con `elysium.*` y Nemeus (antes Gym Tracker) es `nemeus` con `nemeus.*`.
Desde el 30-12-2026, Ethia (la app de hábitos, antes Kosmia) es `ethia` con `ethia.*`, y Elysium
para Android entra con su propio tipo, `movil` (claves `movil.*`; nunca es centro ni principal).
Mientras queden apps sin actualizar, el servidor copia cada clave y cada evento a su gemelo con
el nombre de antes (`supabase/renombrar.sql`, enlazados con `copia_de`): las apps nuevas usan
SOLO los nombres nuevos, y un aparato que se unió con el tipo viejo llama una vez a
`eco_cambiar_tipo` al arrancar. En lo que sigue, donde pone `lucero`, `cristal`, `gym` o
`kosmia`, léase `glaux`, `elysium`, `nemeus` o `ethia`.

## Ideas básicas

- **Casa**: todos los aparatos y programas de una persona. Glaux en el móvil
  la crea (Ajustes › Tus apps conectadas) y es su **principal**: sus datos son
  la verdad.
- Cada aparato entra **anónimo** (`POST /auth/v1/signup` con `{}`) y se une con
  un **código de 8 letras** que da otro aparato de la casa (10 minutos, un uso).
- **Eventos** (`eco_eventos`): órdenes de un aparato a otro. El que las recibe
  las aplica y llama a `eco_hecho(id, resultado)`.
- **Estado** (`eco_estado`): lo último que publica cada uno de sí mismo, una
  fila por clave. La clave empieza por el tipo del aparato.

Tipos de aparato: `glaux`, `elysium`, `nemeus`, `ethia`, `movil`, `bloqueador`,
`launcher`, `jarvis` y `otro`, y mientras dure el cambio de nombre también los de antes
(`lucero`, `cristal`, `gym`, `kosmia`). Destinos de un evento: esos mismos (menos `otro`)
y `todos`.

## Cómo se conecta un programa (cualquier lenguaje)

URL `https://qrovmrhjojparnhbgwdd.supabase.co` y la clave publicable de
`lib/features/grupos/config.dart` (cabecera `apikey`). Con la sesión, además
`Authorization: Bearer <access_token>`.

1. Sesión anónima: `POST /auth/v1/signup` cuerpo `{}` → `access_token`
   (1 hora) y `refresh_token`. Guarda los dos. Renueva con
   `POST /auth/v1/token?grant_type=refresh_token` `{"refresh_token": "..."}`.
   Si pierdes el `refresh_token`, eres un aparato nuevo: toca unirse otra vez.
2. Unirse: `POST /rest/v1/rpc/eco_unirse`
   `{"codigo": "ABCD2345", "mi_tipo": "cristal", "mi_nombre": "PC del usuario"}`
   → `{"ok": true, "casa": "<uuid>"}` o `{"ok": false, "error": "..."}`.
3. De vez en cuando: `POST /rest/v1/rpc/eco_hola` `{}` →
   `{"conectado", "casa", "yo", "tipo", "nombre", "principal", "soyPrincipal"}`.
   Elysium lo hace a diario para que Supabase no pause el proyecto (el plan
   gratis lo pausa tras una semana sin uso).

Funciones (todas `POST /rest/v1/rpc/<nombre>`):

| Función | Cuerpo | Devuelve |
|---|---|---|
| `eco_crear_casa` | `mi_tipo`, `mi_nombre` | uuid de la casa |
| `eco_codigo` | — | `{"codigo", "caduca_en"}` |
| `eco_unirse` | `codigo`, `mi_tipo`, `mi_nombre` | `{"ok", "casa"}` / `{"ok": false, "error"}` |
| `eco_hola` | `mi_nombre` (opcional) | estado de la conexión |
| `eco_hacer_principal` | — | (solo Glaux) |
| `eco_enviar` | `para`, `tipo`, `datos` | id del evento |
| `eco_hecho` | `evento`, `resultado` | — |
| `eco_publicar` | `clave`, `datos` | — |

Leer (REST normal; las reglas solo dejan ver lo de tu casa):

- Eventos para mí: `GET /rest/v1/eco_eventos?para=in.(cristal,todos)&id=gt.<último>&order=id.asc`
- Un estado: `GET /rest/v1/eco_estado?clave=eq.lucero.resumen&select=datos,actualizado_en`
- Los aparatos: `GET /rest/v1/eco_aparatos?select=usuario,tipo,nombre,visto_en`
- Quitar un aparato (p. ej. un móvil perdido): `DELETE /rest/v1/eco_aparatos?usuario=eq.<uuid>`

En tiempo real: Realtime de Supabase, `postgres_changes` en `eco_eventos`
(INSERT) y `eco_estado` (INSERT/UPDATE) con filtro `casa_id=eq.<casa>`.

Límites: 300 eventos por hora y casa; `datos` de un evento ≤ 8 KB y siempre un
objeto; un estado ≤ 128 KB; los eventos se borran a los 30 días; 20 aparatos
por casa.

## Fechas

Las fechas van **en hora de aquí** (Canarias), como texto:
`"2026-11-26"` (día) o `"2026-11-26T18:30"` (día y hora). Así Jarvis (una IA)
las escribe sin líos. Las horas sueltas, `"18:30"`. Los días de la semana,
`1` = lunes … `7` = domingo.

## Eventos para Glaux (`para: "lucero"`)

Los aplica **cada** Glaux conectado (móvil, tablet, PC), y todos acaban
igual: lo que crean tiene un id sacado del evento, así que aplicarlo dos veces
o en dos aparatos no duplica nada. El primero que lo aplica rellena
`hecho_en` y `resultado`.

### `habito.hecho`

Marca un hábito (beber agua, ir al gimnasio, he estudiado...).

```json
{"buscar": "agua", "icono": "agua", "fecha": "2026-11-23", "hecho": true}
```

- `id` (opcional): el id del hábito tal como sale en `lucero.resumen` (lo usa
  el launcher). Si está y existe, manda sobre lo demás.
- `buscar`: un trozo del nombre del hábito (sin importar mayúsculas ni tildes).
- `icono`: la clave del icono del hábito (`gimnasio`, `agua`, `estudiar`, `leer`...);
  se mira antes que `buscar`. Hace falta uno de los dos.
- `fecha` (opcional, hoy por defecto) y `hecho` (opcional, `true`).
- Resultado: el nombre del hábito, o `error: no hay ningún hábito que se
  llame así`.

### `tarea.nueva`

```json
{"titulo": "Examen de Física", "tipo": "examen", "fecha": "2026-11-26",
 "asignatura": "física", "detalle": "Temas 3 y 4"}
```

- `tipo`: `examen`, `entrega`, `tarea`, `estudio` u `otro` (recordatorio).
  Por defecto, `tarea`.
- `fecha` (opcional): solo cuenta el día.
- `asignatura` (opcional): se busca por nombre ("fisica" encuentra "Física y
  Química").
- Glaux ya avisa solo de los exámenes (3 días y 1 día antes) y de las
  entregas (el día antes). Para un "recuérdamelo el miércoles", Jarvis manda
  además un `tarea.nueva` de tipo `otro` con fecha del miércoles.
- Resultado: `id:<id de la tarea>`.

### `tarea.hecha`

```json
{"id": "eco-…", "hecha": true}
```

### `estudio.castigo`

El bloqueador, cuando abres Reels (o lo que sea) en horas de estudio.

```json
{"minutos": 5, "motivo": "Reels de Instagram", "app": "com.instagram.android"}
```

- `minutos`: de 1 a 30.
- Suma esos minutos al objetivo de estudio de **hoy** (se ve en Hoy y en el
  Pomodoro). Si el Pomodoro está en marcha concentrándote, además lo alarga.
- Resultado: `+5 min (hoy: 10 de castigo)`.

### `estudio.sesion`

Estudio hecho fuera del Pomodoro de Glaux.

```json
{"minutos": 30, "inicio": "2026-11-23T18:30", "asignatura": "física"}
```

- `minutos`: de 1 a 240. `inicio` opcional (ahora menos los minutos).

### `pomodoro.accion`

```json
{"accion": "empezar"}
```

`empezar`, `pausar`, `reiniciar`, `saltar` o `alargar` (con `"minutos"`).
Solo se aplica si el evento tiene menos de 2 minutos (un "empieza el
Pomodoro" de hace una hora ya no vale) y en el Glaux que esté abierto.

## Eventos para Ethia (`para: "ethia"`, antes `kosmia`)

Ethia es la app de hábitos (antes Kosmia). Necesita `renombrar.sql` aplicado (añade
los tipos `ethia` y `kosmia`; lo de `kosmia.sql` va dentro). Lo que se manda a `kosmia`
le llega también como `ethia`, y al revés. Lee los eventos cada hora y al abrirse,
los aplica y los cierra con `eco_hecho`.

### `habito.hecho`

Igual que el de Glaux, más cantidades:

```json
{"icono": "gimnasio", "fecha": "2026-12-23", "hecho": true}
{"buscar": "agua", "valor": 2}
{"id": "…", "valor": 45, "modo": "poner"}
```

- `id`, `icono`, `buscar`, `fecha` y `hecho` como en Glaux.
- `valor` (opcional): unidades o minutos que se **suman** a lo de ese día
  (`"modo": "poner"` para fijarlo). Sin `valor`, `hecho: true` llega a la meta.
- En un hábito de «dejar de», `hecho: false` es una recaída.
- Resultado: el nombre del hábito, o `error: no hay ningún hábito que se llame así`.

### `habito.nuevo`

```json
{"texto": "Leer 20 min L X V"}
{"nombre": "Beber agua", "icono": "agua", "dias": [1, 2, 3, 4, 5], "hora": "10:00"}
```

El id sale del evento (`eco-<id>`): aplicarlo dos veces no lo duplica.

## Estados

### `lucero.resumen` (lo publica el Glaux principal)

Todo lo que el launcher, el bloqueador, Elysium y Jarvis necesitan saber de
los estudios. Trae la semana entera, no solo hoy, para que cada uno calcule
"lo que toca ahora" aunque Glaux lleve horas cerrado.

```json
{
  "v": 1,
  "generado": "2026-11-23T07:30:00Z",
  "aparato": "Galaxy A57",
  "hoy": "2026-11-23",
  "asignaturas": [{"id": "…", "nombre": "Física", "color": "#7aa2f7"}],
  "jornada": {"diasLectivos": [1, 2, 3, 4, 5]},
  "clases": [{"dia": 1, "inicio": "08:30", "fin": "09:25", "asignatura": "…", "aula": "B12"}],
  "recreos": [{"dia": 1, "inicio": "11:15", "fin": "11:45"}],
  "diasSinClase": [{"fecha": "2026-12-07", "motivo": "Puente"}],
  "actividades": [{"nombre": "Voleibol", "dias": [2, 4], "inicio": "16:00", "fin": "17:30", "lugar": "…"}],
  "tareas": [{"id": "…", "tipo": "examen", "titulo": "…", "fecha": "2026-11-26",
              "asignatura": "…", "detalle": "…", "hecha": false}],
  "habitos": [{"id": "…", "nombre": "Beber agua", "icono": "agua", "dias": [1, 2, 3, 4, 5, 6, 7],
               "hora": "18:30", "hechos": ["2026-11-22", "2026-11-23"]}],
  "estudio": {"fecha": "2026-11-23", "minutosHoy": 35, "objetivo": 60,
              "castigo": 5, "minutosSemana": 120},
  "pomodoro": {"fase": "concentracion", "enMarcha": true, "enPausa": false,
               "fin": "2026-11-23T18:55:00Z"},
  "colores": {"acento": "#…", "sobreAcento": "#…", "fondo": "#…", "superficie": "#…",
              "texto": "#…", "textoSecundario": "#…", "esOscuro": true}
}
```

- `tareas`: las que no están hechas, de hace 14 días a dentro de 60 (y las
  que no tienen fecha), como mucho 150.
- `habitos.hechos`: los últimos 14 días.
- `estudio.objetivo` ya **no** incluye el castigo: el de hoy es
  `objetivo + castigo`.
- `colores`: los de Glaux en ese momento, para que el launcher vaya a juego.

### `ethia.habitos` (lo publica Ethia; antes `kosmia.habitos`)

```json
{"v": 1, "generado": "…", "aparato": "SM-A576B", "hoy": "2026-12-23",
 "anillo": 0.6, "hechos": 3, "total": 5,
 "habitos": [{"id": "…", "nombre": "Beber agua", "icono": "agua", "color": "#e2e2e7",
              "tipo": "cantidad", "meta": 8, "unidad": "vasos", "frecuencia": "Cada día",
              "dias": [1, 2, 3, 4, 5, 6, 7], "hora": "10:00", "momento": "manana",
              "racha": 12, "tocaHoy": true, "hoy": {"valor": 5, "hecho": false},
              "hechos": ["2026-12-22"], "valores": {"2026-12-22": 8}}]}
```

- `hechos`: los días cumplidos de los últimos 60; `valores`: lo que se hizo cada
  día en los de cantidad, tiempo o «dejar de».
- `ethia.libro.<aparato>` (antes `kosmia.libro.<aparato>`): todo lo de una Ethia
  (hábitos y 120 días de registros) para que tus otras Ethia se junten con ella (gana
  el cambio más nuevo).
- El servidor copia cada clave `kosmia.*` a `ethia.*` y al revés, así que una Kosmia
  sin actualizar y una Ethia nueva se ven entre ellas.

### Otros (los irán publicando)

- `bloqueador.estado`: modo (`estudio`, `gimnasio`, `libre`), hasta cuándo,
  castigos de hoy.
- `cristal.estado`: el PC encendido, qué suena, si estás jugando.
- `gym.estado`: lo mismo que Nemeus le cuenta hoy a Elysium.

## El centro: Elysium (desde el 24/11/2026)

- La casa la crea **Elysium** (el PC) y él es su **centro** (`eco_casas.centro`). Las demás apps (Glaux, Enfoque, Nemeus, Jarvis) se unen con el código (o el QR) que da Elysium.
- **A Elysium le llega todo**: castigos, hábitos hechos, entrenos, tareas… (`eco_enviar('cristal', …)`). Él decide y **manda a cada app lo importante**: eventos dirigidos a ella y sus estados `cristal.*` (solo los publica el centro).
- **Con el PC apagado** nada se pierde: los eventos esperan en `eco_eventos` y cada app sigue publicando su propio estado (`lucero.resumen`, `bloqueador.*`, `gym.*`). Elysium lo recoge al encenderse.
- Lo de una misma app entre aparatos (p. ej. las rutinas de Enfoque entre el móvil y la tablet, `bloqueador.rutinas`) va directo, sin pasar por Elysium.
- `eco_hola()` cuenta `centro`, `soyCentro` y `hayCentro`; `eco_hacer_centro()` (solo un Elysium) cambia de centro si hay más de un PC.
- El **principal** sigue siendo el Glaux cuyos datos mandan (el móvil), por si hay Glaux en varios aparatos. En una casa que crea el PC, el primer Glaux que entra se queda como principal.
- **Un solo QR (desde el 30/12/2026):** el PC enseña un QR con un código de casa; Elysium para Android lo escanea y entra con el tipo `movil`. Después le pasa a cada app de la familia del mismo móvil (Glaux, Ethia, Nemeus) un código de un solo uso que pide con `eco_codigo()`, y cada una entra sola con `eco_unirse` (contrato CASA v1 entre Elysium Móvil y cada app: se comprueban las firmas de las dos apps y nunca sale la sesión de Elysium Móvil).
- Puede haber **hasta 5 códigos vivos a la vez** en una casa (10 minutos y un uso cada uno); al pedir el sexto se quita el más viejo. Ningún aparato puede leer la lista de códigos.
- **Glaux con Elysium Móvil** (Android; `lib/features/ecosistema/casa_elysium.dart` y `android/.../Casa.kt`):
  - Si no está en ninguna casa, lo prueba al abrirse y al volver a la app, como mucho cada 30 minutos, y al momento cuando Elysium Móvil avisa de que ha entrado en una (CASA_LISTA).
  - No lo prueba si el usuario se desconectó a mano o lo quitaron desde otro aparato. Entonces solo vuelve a entrar con un código o con el botón.
  - Si Elysium Móvil pasa el servidor de su casa (`srv` y `k`, del QR del PC), Glaux lo guarda en `eco.srv` y `eco.k` y lo usa en vez del de dentro. Cada servidor guarda su sesión anónima aparte: la del de dentro sigue en `grupos.sesion`.
  - Si ya está en otra casa, no se cambia solo.
