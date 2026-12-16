# Producto: cómo funciona Citas Fisio

## El problema

Hoy las citas se coordinan así, una vez por cada rama:

1. El entrenador pide por el grupo de WhatsApp que le escriban por privado quienes
   necesitan fisio.
2. Cada jugador le explica su molestia y su disponibilidad.
3. El entrenador ordena la lista por prioridad (de memoria o en notas) y la pasa a
   coordinación.
4. Coordinación junta las listas de las dos ramas y reparte los turnos a mano.

Problemas: muchos mensajes privados, listas que no existen en ningún sitio, fusión manual
de dos listas sin criterio común, ningún historial y datos de salud circulando por chats
personales.

## Equipo de fisioterapia y capacidad

| Profesional | Días | Horario | Servicios |
|---|---|---|---|
| Fisioterapeuta 1 | Lunes y martes | 19:00–21:00 | Fisioterapia y presoterapia, en paralelo |
| Fisioterapeuta 2 | Variable (normalmente miércoles y jueves) | Variable cada semana | Por definir |

- Turnos de 15 minutos → Fisioterapeuta 1: 8 turnos por día y servicio, **32 por semana**
  (16 de fisio + 16 de presoterapia).
- Profesionales, días, horarios, duración y servicios **son configurables** (no van fijos
  en el código).

### Horarios: plantillas + franjas de cada semana

- **Plantilla (horario habitual):** lo que se repite cada semana. Hoy solo la tiene el
  Fisioterapeuta 1 (lunes y martes, 19:00–21:00, los dos servicios). La gestiona el admin.
- **Franjas de la semana:** las franjas reales con fecha. Al abrir la semana, la app copia
  las plantillas como franjas.
- **Fisioterapeuta 2:** no tiene plantilla. Coordinación carga sus franjas a mano durante el
  lunes o martes, cuando ya sabe cuántos jugadores quedan en espera o derivados.
- **Festivos y cambios puntuales:** se editan o se quitan las franjas de esa semana. Si una
  franja ya tiene citas, se marca como **cancelada** (con motivo): sus citas pasan a
  CANCELADA y los jugadores vuelven a la espera.
- Una franja por profesional, servicio y día. Cada franja define su duración de turno y
  debe dividirse exacta en turnos. Los turnos se calculan siempre desde las franjas.
- **Sesiones más largas:** por defecto una cita ocupa un turno, pero coordinación puede
  ampliarla al asignar (2 turnos = 30 minutos, 3 = 45…). Ocupa turnos seguidos de la misma
  franja y la base de datos impide que se solape con otra cita.

## Roles

| Rol | Cuenta | Qué hace |
|---|---|---|
| Jugador/a | **No** | Rellena el formulario. Ve su turno en el mensaje del grupo de WhatsApp |
| Entrenador/a (una por rama) | Sí | Revisa, valida, ordena y envía a coordinación las solicitudes de su rama. Ve la valoración del fisio de sus jugadores |
| Coordinación | Sí | Reparte los turnos de las dos ramas. Tiene la última palabra. Deriva al Fisioterapeuta 2. Gestiona cancelaciones. Puede hacer todo lo del entrenador en las dos ramas (validar y ordenar si el entrenador no llega a tiempo) |
| Coordinación suplente | Sí | Mismos permisos que coordinación; puede actuar en cualquier momento |
| Fisioterapeutas | Sí | Ven su agenda con el motivo de cada cita, marcan asistencia y dejan su valoración |
| Admin | Sí | Configura la app y supervisa. **No interviene** en solicitudes ni citas. Acceso completo de lectura, incluidos datos de salud |

Cada persona del staff tiene **un solo rol**. Los permisos de coordinación incluyen los del
entrenador en las dos ramas.

Hay un único admin por ahora.

## Ciclo semanal (una sola ronda)

| Fase | Qué pasa | Quién | Cómo termina |
|---|---|---|---|
| Abierta | Se abre **sola el domingo a las 00:00** (se crea la semana y se generan las franjas de las plantillas). El formulario acepta solicitudes | Jugadores | Cierre automático el lunes a las 12:00 |
| Revisión | Empieza sola al cerrar el formulario. Cada entrenador valida y ordena las de su rama | Entrenadores | Botón "Enviar a coordinación". **Sin plazo fijo**: coordinación decide cuándo deja de esperar |
| Asignación | Coordinación reparte los turnos de lunes y martes | Coordinación | Empieza con el botón "Empezar reparto" (las ramas que no enviaron su lista las valida y ordena coordinación, o sigue el orden sugerido). Termina con el botón "Publicar" |
| Publicada | Mensaje de WhatsApp generado, agenda del fisio activa, derivaciones al Fisioterapeuta 2 | Coordinación, fisios | Se cierra sola al abrirse la semana siguiente |
| Cerrada | Queda en el archivo de semanas | — | — |

- Coordinación puede **saltarse una semana** (sin partido, vacaciones): esa semana no se abre.
- Horarios en hora de España (Europe/Madrid). Los horarios de apertura y cierre son
  configurables.

## Estados de una solicitud

```
RECIBIDA ─► VALIDADA ─┬─► ASIGNADA ─┬─► ATENDIDA
   │      (entrenador) │             ├─► NO SE PRESENTÓ
   │                   │             └─► CANCELADA ─► el turno pasa al siguiente en espera
   │                   ├─► DESCARTADA (motivo obligatorio)
   │                   └─► EN ESPERA ─┬─► ASIGNADA (si se libera un turno)
   │                                  ├─► DERIVADA AL FISIOTERAPEUTA 2 ─► ASIGNADA ─► …
   │                                  └─► SIN CITA (al cerrar la semana)
   └─► TARDÍA ─► EN ESPERA
```

- **Tardías:** las que llegan con el formulario cerrado van directamente a espera, detrás
  de las que llegaron a tiempo.
- **Sin cita al cerrar la semana:** quedan en espera por si se las deriva al
  Fisioterapeuta 2; si no, se cierran como "sin cita".

## Prioridad y reparto

- La app calcula una **prioridad sugerida** a partir de las respuestas del formulario
  (impide jugar, intensidad del dolor, lesión reciente, minutos jugados, etc.). Los pesos
  son configurables y se definirán con coordinación.
- Cada entrenador puede reordenar su lista y añadir una nota para coordinación.
- **Mezcla de ramas:** por gravedad (puntuación), sin importar la rama, respetando el orden
  interno de cada entrenador.
- **Propuesta automática:** rellena la parrilla respetando orden, servicio pedido y
  disponibilidad de cada jugador. Coordinación la ajusta a mano.
- Lo que no entra pasa a **espera**, en orden.

## Derivación al Fisioterapeuta 2

Dos vías:

| Caso | Motivo | Quién decide | Prioridad |
|---|---|---|---|
| Falta de turno | No hubo hueco lunes ni martes | Coordinación, desde la lista de espera | Normal |
| Seguimiento clínico | El Fisioterapeuta 1 indica que siga con el Fisioterapeuta 2 esa semana | El Fisioterapeuta 1, en su valoración | **Por delante** de las derivaciones por falta de turno |

- En ambos casos coordinación asigna la hora en la agenda del Fisioterapeuta 2.
- El Fisioterapeuta 2 **no** deriva al Fisioterapeuta 1. Si el jugador necesita seguir, vuelve
  a rellenar el formulario y se evalúa con los criterios normales.
- El formulario pregunta si el jugador podría ir miércoles o jueves.

## Valoración del fisio (feedback)

Al terminar cada sesión, el fisio completa en la misma ficha de la solicitud:

- Valoración (texto libre)
- Tratamiento realizado
- Estado para jugar: **Apto / Apto con limitaciones / No apto**
- Seguimiento: **No necesita / Próxima semana / Derivar al Fisioterapeuta 2 esta semana**
  (la última opción solo para el Fisioterapeuta 1)
- Recomendaciones

Reglas:

- Lo ven el entrenador de la rama del jugador, coordinación y el admin. El jugador no (se lo
  explica el fisio en persona).
- **No apto** → aviso destacado en el panel del entrenador.
- **Seguimiento próxima semana** → la app crea la solicitud de la semana siguiente con
  prioridad extra, copiando la disponibilidad anterior.
- Si el fisio marca asistencia pero no deja valoración, le queda pendiente en su agenda.

## Avisos

| Destinatario | Canal | Contenido | Datos de salud |
|---|---|---|---|
| Jugadores y entrenadores | Mensaje generado por la app, publicado por coordinación en el grupo de WhatsApp (enlace `wa.me` / Web Share) | Nombre, día, hora, tipo de cita | No |
| Fisioterapeutas | Agenda privada en la app (y PDF imprimible) | Agenda completa con el motivo | Sí |

- Se genera un mensaje por profesional (Fisioterapeuta 1 y Fisioterapeuta 2).
- Los cambios tras publicar (cancelaciones, sustituciones) generan un mensaje corto de
  cambio o la lista actualizada.
- **Cancelaciones:** el jugador avisa por WhatsApp a coordinación; coordinación lo marca y la
  app sugiere el primero de la espera que encaje en ese turno.
- Al enviar el formulario, el jugador ve una confirmación con la fecha en que se publicará
  la lista. No hay consulta posterior por DNI.
- **Lista pública en vivo:** el mensaje de WhatsApp incluye un enlace a una página con la lista
  siempre actualizada. El enlace es nuevo cada semana, solo funciona con la semana publicada y
  deja de funcionar al cerrarse. Muestra nombre e inicial del apellido ("Juan P.", con la
  división si hay dos iguales), día, hora y tipo de cita. No aparece en buscadores.
- La página no envía avisos: si un cambio afecta a un jugador, coordinación le avisa.
- **Duplicados:** se detectan por documento y se marcan para coordinación.

## Perfil del jugador

Ficha interna del staff con el historial completo de cada jugador, en orden cronológico:
todas sus solicitudes, las sesiones de cada una (profesional, fecha, asistencia) y la
valoración del fisio de cada sesión.

| Rol | Acceso |
|---|---|
| Admin | Todos los jugadores |
| Coordinación | Todos los jugadores |
| Entrenador/a | Solo los jugadores de su rama |
| Equipo de fisioterapia | Todos los jugadores |
| Jugador/a | No (sigue sin cuenta) |

- No necesita tablas propias: se construye uniendo `players → requests → appointments →
  assessments` (más adelante, con una vista SQL `player_history`).
- Ayuda a detectar lesiones recurrentes y a que el Fisioterapeuta 2 vea qué hizo el
  Fisioterapeuta 1 antes de una derivación.

## Panel de administrador

Primera versión:

- **Inicio:** fase de la semana, contadores (solicitudes, ocupación, espera, derivados),
  alertas, listas enviadas por cada entrenador, lista final de cada fisio con el reparto por
  rama (% y número), espera y derivados.
- **Configuración y usuarios:** profesionales y horarios habituales (plantillas), calendario del ciclo,
  pesos de prioridad, ramas y divisiones, plantilla del mensaje de WhatsApp, alta de staff y
  asignación de roles (incluida coordinación suplente).
- **Jugadores:** búsqueda por nombre o documento y acceso al perfil del jugador (ver
  "Perfil del jugador").
- **Estadísticas:** % atendidos, en espera, derivados y no presentados, en total y por rama;
  lesiones más comunes por zona y rama; solicitudes por semana frente a capacidad; reparto
  de turnos por rama y por profesional; derivaciones según su tipo.
- **Archivo de semanas:** de cada semana se guardan las listas completas (las de los
  entrenadores, la final de cada fisio, la espera y los derivados). No se registra quién
  movió qué.

Definición en estadísticas: "atendido" incluye a los derivados al Fisioterapeuta 2.

## Formulario del jugador

Público, sin cuenta. Solo acepta solicitudes con la semana abierta; fuera de plazo se
guardan como tardías. Entre paréntesis, el código que se guarda en la base de datos.

### 1. Quién es (todo obligatorio)

- Nombre y apellidos (por separado).
- Tipo de documento: DNI español (`dni_es`), DNI argentino (`dni_ar`) o pasaporte
  (`passport`), y número. La app lo guarda en mayúsculas, sin puntos, espacios ni guiones.
  Aviso: "usa siempre el mismo documento".
- Rama y división. Si elige Femenino, la división se selecciona sola.
- Estos datos se piden siempre, aunque el jugador ya exista: el formulario es público y no debe
  revelar quién está registrado. Al jugador se lo identifica por su documento.
- Casilla "Recordar mis datos en este dispositivo": guarda solo los datos de este bloque en el
  navegador del jugador, nunca los de salud.
- La letra del DNI español se comprueba para detectar errores al escribirlo.

### 2. Qué pide (obligatorio)

Fisioterapia (`physio`), presoterapia (`pressotherapy`) o cualquiera (sin servicio: decide
coordinación).

### 3. La molestia

| Pregunta | Respuestas | Cuándo |
|---|---|---|
| Zona del cuerpo | Lista de abajo | Siempre, obligatoria |
| Lado | Izquierdo (`left`), derecho (`right`), ambos (`both`) | Solo zonas con lado |
| Descripción | Texto libre | Obligatoria si pide fisio o cualquiera; opcional en presoterapia |
| ¿Cómo ocurrió? | Golpe o contacto (`contact`), sin contacto: sprint, cambio de dirección, salto (`non_contact`), sobrecarga o cansancio (`overuse`), no lo sé (`unknown`) | Fisio o cualquiera |
| ¿Desde cuándo? | En el último partido (`last_match`), esta semana (`this_week`), 1–2 semanas (`one_two_weeks`), más de 2 semanas (`over_two_weeks`), molestia antigua (`chronic`) | Fisio o cualquiera |
| Dolor | 0 a 10 | Fisio o cualquiera |
| ¿Te impide entrenar o jugar? | No me limita (`none`), entreno con molestias (`trains_with_pain`), no puedo entrenar al 100 % (`limited_training`), no puedo jugar (`cannot_play`) | Fisio o cualquiera |
| Minutos en el último partido | No jugué (`none`), menos de 20 (`under_20`), 20–40 (`20_40`), 40–60 (`40_60`), más de 60 (`over_60`) | Fisio o cualquiera |

Si pide solo presoterapia, la versión es corta: zona, lado y un comentario opcional.

**Zonas del cuerpo** (las marcadas con * no preguntan el lado):

| Zona | Código | Zona | Código |
|---|---|---|---|
| Cabeza / cara * | `head` | Cadera / ingle | `hip_groin` |
| Cuello / cervicales * | `neck` | Glúteo | `glute` |
| Hombro | `shoulder` | Muslo anterior (cuádriceps) | `quadriceps` |
| Brazo / codo | `arm_elbow` | Muslo posterior (isquiotibiales) | `hamstring` |
| Muñeca / mano / dedos | `wrist_hand` | Rodilla | `knee` |
| Pecho / costillas * | `chest_ribs` | Pierna / gemelo | `calf` |
| Espalda alta / dorsal * | `upper_back` | Tobillo | `ankle` |
| Zona lumbar * | `lower_back` | Pie | `foot` |
| Abdomen * | `abdomen` | Otra * (se explica en la descripción) | `other` |

### 4. Cuándo puede (obligatorio)

- **Lunes y martes, en bloques de 30 minutos** (19:00, 19:30, 20:00, 20:30). Los bloques se
  calculan a partir de las franjas de esa semana. Al menos un bloque.
- **¿Podrías ir miércoles o jueves?** Sí / No (para una posible derivación al
  Fisioterapeuta 2).

### 5. Consentimiento (obligatorio)

Casilla de aceptación del texto de consentimiento (pendiente de redactar, ver
[privacidad.md](privacidad.md)). Se guarda la fecha y hora en que se aceptó.

Al enviar: confirmación con la fecha en que se publicará la lista.

## Ideas para más adelante

- PWA y notificaciones push.
- Email o WhatsApp automáticos (API de WhatsApp Business).
- Conectar el estado Apto / No apto con las convocatorias de partido.
- Estadísticas por división, jugadores recurrentes y tiempo medio en espera.
