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

- Estilo **formal**, paleta **azul**, **fondo claro** (`--bg: #F4F7FC`, texto azul marino `#0B1F44`).
- Colores de las opciones A–F: `#2563EB`, `#0891B2`, `#4F46E5`, `#0F766E`, `#1E40AF`, `#7C3AED`.
- En todas las pantallas, abajo a la derecha, debe verse el texto pequeño **"Creado por Juan Esteban Herrera"** (`.credit`).
- Efectos al mostrar resultados:
  - Las barras crecen de forma escalonada y los números van subiendo.
  - La respuesta correcta se resalta en verde con un check y confeti.
  - Si la pregunta no tiene respuesta correcta, se resalta la opción "Más votada".
- Toda la interfaz va **en español**.

## Cómo probar

- **Sin Supabase:** deja `supabaseConfig` vacío y sirve la carpeta (por ejemplo, `python3 -m http.server 8000`). Abre `http://localhost:8000` como presentador y el enlace del QR en otras pestañas, que hacen de celulares.
- **Con Supabase:** completa `supabaseConfig.url` y `supabaseConfig.anonKey` (clave pública *anon* o *publishable*, nunca la *service_role* ni la *secret*).

## Convenciones

- Mantener todo en un solo `index.html`, salvo que se pida lo contrario.
- Escapar siempre el texto del usuario con `esc()` antes de insertarlo en HTML.
- Cualquier cambio en las tablas se hace también en `supabase/schema.sql`, y se actualiza `README.md` cuando cambie algún paso de instalación.
