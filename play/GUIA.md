# Cómo publicar Bitácora en Google Play (guía para Javi)

Todo lo técnico ya está hecho: el paquete para Google Play (.aab) se compila y
firma solo en GitHub, y en esta carpeta tienes los textos, el icono, el
gráfico destacado, las capturas y las respuestas de los formularios. Lo que
queda solo lo puedes hacer tú, porque va a tu nombre.

Tiempo total: unos 20 días, casi todo esperando.

| Paso | Qué | Cuánto tarda |
|---|---|---|
| 1 | Crear la cuenta de desarrollador (25 $) | 15 min + 1-3 días de verificación |
| 2 | Poner la clave de subida en GitHub | 5 min |
| 3 | Crear la app y rellenar la ficha | 45 min |
| 4 | Prueba cerrada con 12 personas | 14 días seguidos |
| 5 | Pedir acceso a producción | 10 min + hasta 7 días |
| 6 | Publicar | unos días de revisión |

---

## 1. Cuenta de desarrollador

1. Entra en https://play.google.com/console/signup con la cuenta de Google que
   quieras usar para siempre (no se puede cambiar después).
2. Elige **«Para ti» (cuenta personal)**. Es la más sencilla y sirve.
3. Nombre de desarrollador: **`Utraque Unum`**. Es lo que verá la gente
   debajo del nombre de la app (que sigue siendo «Bitácora: Diario político»).
   Con una cuenta personal, Google enseña además tu nombre legal y tu país en
   la ficha. El nombre de desarrollador se puede cambiar cuando quieras.
   **Ojo:** en el perfil de pagos va tu **nombre real, como en el DNI**. Si
   pones ahí «Utraque Unum», la verificación de identidad falla. Se corrige en
   https://payments.google.com/#settings → Nombre → Editar (puede tardar hasta
   5 días laborables).
4. Paga los **25 $** (pago único, nunca más).
5. Verifica tu identidad con el **DNI** y tu teléfono. Google también puede
   pedirte que instales la app **Play Console** en tu Android para confirmar
   que tienes un móvil. Tarda de horas a pocos días.
6. Correo de contacto: es **público** en la ficha. Si no quieres mostrar el
   tuyo, crea uno solo para la app.

Tu dirección postal no se muestra mientras la app sea gratis y sin pagos.

## 2. Clave de subida en GitHub (para que el .aab se firme solo)

La clave ya existe; está en la carpeta del proyecto `bitacora/firma-play/`.
**No la subas nunca al repositorio** (ya está bloqueada en `.gitignore`).

1. Abre https://github.com/fmateosguillen/bitacora/settings/secrets/actions
2. **New repository secret**:
   - Nombre: `UPLOAD_KEYSTORE_BASE64`
   - Valor: todo el texto de `subida-play.jks.base64`
3. Otro secreto:
   - Nombre: `UPLOAD_KEYSTORE_PASSWORD`
   - Valor: el texto de `contrasena.txt`
4. Guarda una copia de `subida-play.jks` y `contrasena.txt` en un sitio seguro
   (un pendrive, tu gestor de contraseñas). Si se pierde, Google la puede
   cambiar, pero tarda unos días.

Desde ese momento, cada compilación de GitHub deja también el archivo
`Bitacora-….aab`. Para bajarlo: pestaña **Actions → APK Android → la última
ejecución en verde → Artifacts → bitacora-google-play** (viene en un .zip;
dentro está el .aab). Si quieres uno al momento, en esa misma pantalla pulsa
**Run workflow**.

## 3. Crear la app y rellenar la ficha

1. Play Console → **Crear app**.
   - Nombre: `Bitácora: Diario político`
   - Idioma predeterminado: **Español (España) – es-ES**
   - App o juego: **App**. Gratis o de pago: **Gratis** (no se puede cambiar
     a pago después, y no hace falta: las donaciones irán aparte).
   - Acepta las declaraciones.
2. **Ficha principal**: copia los textos de [`ficha-tienda.md`](ficha-tienda.md)
   y sube los gráficos de `play/graficos/`:
   - Icono: `icono-512.png`
   - Gráfico destacado: `grafico-destacado-1024x500.png`
   - Capturas de teléfono: las 8 de `capturas/`, en orden.
3. **Contenido de la app**: sigue [`contenido-app.md`](contenido-app.md)
   formulario por formulario.
4. **Firma de apps de Google Play**: déjala activada (es lo normal). Google
   guarda la clave final y tú solo usas la de subida.
5. **Países**: España (o todos, si prefieres; la app está en castellano).

## 4. Prueba cerrada: 12 personas durante 14 días

Google lo exige a las cuentas personales nuevas antes de publicar para todo
el mundo: al menos **12 personas apuntadas a la prueba durante 14 días
seguidos**.

1. Play Console → **Probar y publicar → Pruebas → Prueba cerrada → Crear
   canal** (o usa «Alpha»).
2. **Testers**: crea una lista de correos con al menos **14-15 personas**
   (pon de más, por si alguien se desapunta). Tienen que ser cuentas de
   Google (Gmail) y móviles Android. Familia, amigos, compañeros.
3. **Crear versión** → sube el `.aab` → notas: «Primera versión de Bitácora».
   → **Revisar y lanzar**.
4. Cuando Google la revise (horas o un par de días), copia el **enlace de
   participación** y mándaselo a los testers. Cada uno debe:
   - abrir el enlace con su cuenta de Google y pulsar **«Hacerse tester»**,
   - instalar la app desde Google Play,
   - **no desapuntarse** en los 14 días y abrirla de vez en cuando.
5. Durante esos días, si sale algo nuevo, sube otro .aab a la prueba cerrada.
   Google valora que la app se use y se actualice.

Los testers que ya tengan la APK de GitHub deben **desinstalarla antes**: la
de Google Play va firmada con otra clave y no se instala encima.

## 5. Pedir acceso a producción

A los 14 días aparece el botón **«Solicitar acceso a producción»** en el
Panel. Te hace unas preguntas. Ideas para responder:

- Cómo encontraste testers: familia y amigos, de forma directa.
- Qué te dijeron y qué cambiaste: lo que haya salido en esos días.
- Para quién es la app: personas en España que quieren entender la política
  sin ruido.
- Por qué está lista: lleva semanas en uso diario, se actualiza sola y ha
  pasado la prueba.

Google contesta en unos 7 días o menos.

## 6. Publicar

1. **Producción → Crear versión** → sube el último .aab (o «promociona» el de
   la prueba cerrada).
2. **Revisar y lanzar**. La revisión tarda de horas a pocos días.
3. Desde entonces la app se actualiza sola en los móviles cada vez que subas
   un .aab nuevo. Los datos (noticias, leyes…) se siguen actualizando sin
   subir nada, igual que ahora.

## Coste

- 25 $ una sola vez. Nada más: Google Play no cobra mantenimiento, y la
  compilación en GitHub es gratis. El tope de 2 €/mes no se toca.

## Si Google rechaza algo

Te llega un correo con el motivo. Pásamelo y lo arreglamos.
