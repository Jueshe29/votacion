# Votación en vivo · versión Supabase

App tipo Kahoot para preguntas de selección múltiple. Tú proyectas la pregunta, el público vota desde el celular escaneando un código QR y los resultados aparecen en tiempo real.

Es gratis: usa **Supabase** (plan Free) para los votos y **GitHub Pages** para publicar la página.

## Archivos

| Archivo | Para qué sirve |
|---|---|
| `index.html` | Toda la app: vista del presentador y vista del celular |
| `supabase/schema.sql` | Script que crea las tablas, la seguridad y el tiempo real en Supabase |
| `CLAUDE.md` | Contexto del proyecto para Claude Code (lo lee solo al abrir la carpeta) |

> **Pruébala sin configurar nada:** abre `index.html` en el navegador. Funciona en *modo demostración*, que sirve para ver el diseño. En ese modo los votos solo se comparten entre pestañas del mismo navegador.

---

## Paso 1 · Crear el proyecto en Supabase (unos 10 minutos)

1. Entra a <https://supabase.com>, haz clic en **Start your project** e inicia sesión con tu cuenta de GitHub.
2. **New project**:
   - **Name:** `votacion`
   - **Database password:** genera una y guárdala. La app no la usa, pero Supabase la pide.
   - **Region:** elige la más cercana, por ejemplo *East US*.
   - Luego **Create new project** y espera 1 o 2 minutos.
3. **Crear las tablas:** menú izquierdo → **SQL Editor** → **New query** → pega todo el contenido de `supabase/schema.sql` → **Run**. Debe decir *Success. No rows returned*.
4. **Activar el acceso anónimo:** **Authentication** → **Sign In / Providers** → activa **Allow anonymous sign-ins** → **Save changes**.
   Así el público vota sin crear cuenta.
5. **Copiar las llaves:** haz clic en **Connect**, arriba, o ve a **Project Settings** → **API**. Copia dos datos:
   - **Project URL**, por ejemplo `https://abcdefgh.supabase.co`
   - La clave pública: **anon public** o **publishable** (`sb_publishable_…`)

   ⚠️ **Nunca** uses la clave `service_role` ni la `secret`, porque dan control total de tu base de datos.

## Paso 2 · Poner las llaves en la app

Abre `index.html` con cualquier editor de texto, busca `const supabaseConfig` (está al inicio del código) y pega tus datos:

```js
const supabaseConfig = {
  url: "https://abcdefgh.supabase.co",
  anonKey: "eyJhbGciOi..."
};
```

Es normal que esta clave quede visible en la página: es pública por diseño, y la seguridad la ponen las reglas del script SQL.

## Paso 3 · Publicar en GitHub Pages

1. En <https://github.com> crea un repositorio **público** nuevo llamado `votacion`.
2. *Add file* → **Upload files** → sube `index.html`, `README.md`, `CLAUDE.md` y la carpeta `supabase` → **Commit changes**.
3. **Settings** → **Pages** → en *Branch* elige `main` y la carpeta `/ (root)` → **Save**.
4. En 1 o 2 minutos tu app estará en `https://TU-USUARIO.github.io/votacion/`.

## Paso 4 · Usarla en una sesión

1. Abre tu enlace en el computador conectado al proyector.
2. Las 15 preguntas ya vienen cargadas (están en `SURVEY`, dentro de `index.html`). Solo elige el tiempo por pregunta.
3. **Iniciar votación** → aparecen el QR y el código. Verás cuántos participantes se van uniendo.
4. **Comenzar** → aparece la transición con el escudo, luego la pregunta se proyecta y los celulares muestran las opciones.
5. Los resultados se muestran solos cuando se acaba el tiempo o cuando todos han respondido. También puedes mostrarlos con **Mostrar resultados**. Después de las barras aparece el **podio** con la celebración.
6. Al final verás los resultados finales con el ganador de cada pregunta y podrás descargarlos en CSV (se abre en Excel).
7. **↺ Reiniciar** borra todos los votos y todos los participantes, y vuelve a la sala de espera. El QR no cambia. Quien tenga la página abierta verá "La votación se reinició" y debe tocar **Volver a entrar**; quien la haya cerrado vuelve a escanear el QR. Para que funcione, `schema.sql` debe estar ejecutado en su versión más reciente.

**Atajos de teclado:** `→`, `Espacio` o `Enter` avanzan al siguiente paso. `F` activa la pantalla completa.

## Antes de cada presentación: la pausa del plan gratuito

Supabase **pausa los proyectos gratuitos que pasan una semana con poca actividad**. Tus datos no se pierden. Si no has usado la app en varios días:

1. Entra a <https://supabase.com/dashboard> **el día antes**.
2. Si el proyecto dice *Paused*, haz clic en **Resume project** y espera unos minutos.

Supabase te avisa por correo antes de pausarlo.

## Límites del plan gratuito

- Hasta 200 conexiones simultáneas en tiempo real, que alcanzan para un auditorio grande.
- Máximo 2 proyectos activos.

## Problemas frecuentes

| Mensaje | Solución |
|---|---|
| "Activa los inicios de sesión anónimos…" | Repite el paso 1.4 |
| "Revisa que hayas ejecutado el script SQL" | Repite el paso 1.3 |
| No se conecta o la página se queda cargando | Revisa que el proyecto no esté pausado y que la URL y la clave estén bien copiadas |
| Los votos no aparecen en vivo | Vuelve a ejecutar `schema.sql`: la última parte activa el tiempo real |

---

Creado por Juan Esteban Herrera
