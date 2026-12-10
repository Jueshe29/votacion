# Votación en vivo — contexto para Claude Code

App web tipo Kahoot para preguntas de **selección múltiple**. El presentador proyecta la pregunta y el público vota desde el celular escaneando un código QR. Los resultados se muestran en tiempo real con animaciones.

Autor: **Juan Esteban Herrera**, residente de medicina interna (HUSI). Se usa en sesiones académicas, clubes de revista y clases.

## Arquitectura

- **Un solo archivo: `index.html`**, con HTML, CSS y JavaScript (módulo ES) sin paso de compilación. Se publica tal cual en **GitHub Pages**.
- **Backend: Supabase** (plan gratuito):
  - Auth anónima. Cada navegador recibe un `user_id` estable.
  - Tablas `sessions`, `participants` y `votes`, protegidas con RLS.
  - Realtime con `postgres_changes`.
  - Todo el esquema está en `supabase/schema.sql`, que se puede ejecutar varias veces sin duplicar nada.
- **Librerías por CDN:**
  - `@supabase/supabase-js@2` (ESM de jsDelivr)
  - `qrcodejs` (cdnjs)
  - `canvas-confetti` (jsDelivr)
  - Fuente: Plus Jakarta Sans (Google Fonts)
- **Capa de datos por rutas.** La lógica de la app habla con un objeto `B` que expone `get`, `set`, `update`, `setOnce`, `on`, `ts` y `now`, y trabaja con rutas tipo Firebase:
  - `sessions/CODE`
  - `participants/CODE/UID`
  - `votes/CODE/PREGUNTA/UID`

  Hay dos implementaciones:
  - `supabaseBackend()` traduce esas rutas a las tablas y mantiene una caché por sesión, alimentada por consultas y por Realtime.
  - `demoBackend()` usa `localStorage` y funciona cuando `supabaseConfig` está vacío, solo entre pestañas del mismo navegador.
- **Rutas de la página:**
  - `index.html` → presentador: editor de preguntas → sala de espera con QR → pregunta → resultados → resumen.
  - `index.html?s=CODIGO` → vista del celular (votante).
  - `index.html?unirse` → formulario para escribir el código a mano.
- **Estados de una sesión:** `lobby` → `question` → `results` → (siguiente pregunta) → … → `ended`.
- **Hora de inicio de cada pregunta:** `started_at` lo pone un trigger en el servidor, y el cliente corrige la diferencia de reloj con `rpc('server_now')`.

## Reglas de diseño (no cambiar sin pedirlo)

- Tema **navideño de Medicina Interna Javeriana**: fondo crema (`--bg: #FBF9F5`), rojo `#B3121F` (acento y botones), azul marino `#14296B` (texto) y dorado `#B8862B`.
- Las opciones de respuesta son **blancas con letra negra** (más fáciles de leer); la letra A–F va en un cuadro azul marino. No usar un color distinto por opción.
- El público se une **solo con el QR**: no mostrar el código de letras ni la dirección `?unirse` en la proyección.
- La pantalla de inicio y la sala de espera muestran en grande los créditos (`CREDITS`): "Preguntas creadas por: Manuela Rodríguez y Manuelita Pardo" y "Página web creada por: Juan Esteban Herrera".
- Imágenes en `img/`: `banner.webp` (escudo + "Medicina Interna Javeriana", usado en inicio, sala de espera y transiciones) y `escudo.webp` (solo el escudo, clase `.crest`).
- En todas las pantallas, abajo a la derecha, debe verse **"Creado por Juan Esteban Herrera"** en tamaño grande y legible (`.credit`).
- Efectos al mostrar resultados:
  - Las barras crecen de forma escalonada y los números van subiendo.
  - Luego aparece el **podio** (top 3, los empates comparten puesto) con el escudo, serpentinas (`streamers()`) y confeti (`celebrate()`).
  - Entre preguntas hay una transición con el banner (`playTransition()`).
- Toda la interfaz va **en español**.

## Encuesta única

- **Sin temporizador ni avance automático**: cada pregunta sigue abierta hasta que el presentador pulsa "Mostrar resultados" (las sesiones se crean con `duration: 0` y la vista ignora `duration`).
- La app se usa para **una sola encuesta**: las 15 preguntas están fijas en `SURVEY` (en `index.html`). No hay editor de preguntas ni respuestas correctas.
- **Reiniciar** (presentador) vuelve la sesión a `lobby`, suma 1 a `sessions.resets` y borra votos y participantes con `B.clearSession()`. Necesita la columna `resets` y las políticas `votos_borrar` y `participantes_borrar` de `schema.sql`. El QR no cambia; los celulares abiertos ven "La votación se reinició" y deben tocar **Volver a entrar** (`V.joined` < `s.resets`).
- Mientras carga, y en la sala de espera del celular, se muestra el banner completo (`.v-banner`).
- **Escala (plan gratuito: 200 conexiones, ~100 mensajes en vivo por segundo):** los celulares usan el modo liviano (`B.setLite(true)`): solo escuchan la tabla `sessions` y consultan los votos con `B.getVotes()` (su propio voto al empezar cada pregunta y todos al mostrar resultados), con un respaldo que consulta la sesión cada 8 s. Solo el proyector escucha `votes` y `participants`. No hacer que los celulares escuchen los votos en vivo.
- Supabase limita los inicios de sesión anónimos a 30 por hora por IP por defecto: para un evento en una misma WiFi hay que subirlo en Authentication → Rate Limits.
- Realtime no envía la columna `questions` en los UPDATE (es grande y Postgres la omite si no cambió): el cliente conserva la que ya tenía.

## Cómo probar

- **Sin Supabase:** deja `supabaseConfig` vacío y sirve la carpeta (por ejemplo, `python3 -m http.server 8000`). Abre `http://localhost:8000` como presentador y el enlace del QR en otras pestañas, que hacen de celulares.
- **Con Supabase:** completa `supabaseConfig.url` y `supabaseConfig.anonKey` (clave pública *anon* o *publishable*, nunca la *service_role* ni la *secret*).

## Convenciones

- Mantener todo en un solo `index.html`, salvo que se pida lo contrario.
- Escapar siempre el texto del usuario con `esc()` antes de insertarlo en HTML.
- Cualquier cambio en las tablas se hace también en `supabase/schema.sql`, y se actualiza `README.md` cuando cambie algún paso de instalación.
