# POSTPOP: pasos para publicar

El juego está completo en el código. Lo que queda son cuentas y claves que
solo puede crear el dueño de las cuentas. Mientras falten, el juego funciona
igual pero sin anuncios reales, sin ligas online y sin subir a las tiendas.
Los pasos de cuentas son los mismos que en cualquier publicación de este
estudio, con los datos de POSTPOP.

| Dato | Valor |
| --- | --- |
| Nombre en el móvil | POSTPOP |
| Nombre en tienda | POSTPOP: Torre de paquetes / POSTPOP: Parcel Tower |
| Bundle id / applicationId | `com.postpopapp.game` |
| Compras | `com.postpopapp.game.<id>` (ver `docs/in-app-purchases.md`) |
| Proyecto Firebase previsto | `postpop-game` |
| Web de privacidad y soporte | `https://postpop-game.pages.dev/` |

## 1. App Store (iOS)

1. App Store Connect → Apps → **+** → nueva app iOS "POSTPOP: Torre de
   paquetes", idioma principal español, bundle id `com.postpopapp.game`
   (regístralo antes en developer.apple.com → Identifiers con Sign in with
   Apple y Push Notifications).
2. Copia el **Apple ID** numérico de la app y guárdalo en GitHub → repo
   `postpop` → Settings → Secrets and variables → Actions → **Variables** →
   `ASC_APP_ID`.
3. En **Secrets** del repo, pon `APP_STORE_CONNECT_KEY_ID`,
   `APP_STORE_CONNECT_ISSUER_ID` y `APP_STORE_CONNECT_API_KEY`. Luego lanza
   el workflow **iOS signing bootstrap** una vez para crear el certificado y
   el perfil de POSTPOP. No reutilices el `.p12` de otra app.
4. Crea los 8 productos de compra con los ids de `docs/in-app-purchases.md`.
5. Cada push a `main` sube una build a TestFlight. Los textos y capturas se
   suben con el workflow **iOS metadata**.

## 2. Google Play (Android)

1. Play Console → Crear app "POSTPOP: Torre de paquetes", juego, gratis.
2. Pon el secreto `SECRETS_ADMIN_TOKEN` (o `ANDROID_BOOTSTRAP_PASSWORD`) y
   lanza el workflow **Android keystore bootstrap** una vez (crea la clave de
   firma de POSTPOP y la guarda como secreto). Añade
   `PLAY_SERVICE_ACCOUNT_JSON` (ver `docs/play-release.md`).
3. En Contenido de la app → Seguridad de los datos, pon como página de
   borrado `https://postpop-game.pages.dev/delete-account/`.
4. Sube la primera build a prueba interna con el workflow **Android Play**,
   y después crea los productos de compra con los mismos ids.

## 3. AdMob

Crea las apps y los 4 bloques (intersticial y recompensado en iOS y en Android) y pega los ids como dice
`docs/admob-setup.md`. Hasta entonces no salen anuncios en release.
Publica `docs/app-ads.txt` en la web del punto 5.

## 4. Firebase (ligas, rankings, estadísticas, push)

Crea el proyecto `postpop-game` con apps iOS y Android
`com.postpopapp.game`, y copia las claves a `lib/core/firebase_config.dart`
(pasos en `docs/firebase-setup.md` y `docs/online-setup.md`). El backend se
despliega desde `backend/` con el proyecto `postpop-game`.

## 5. Web de privacidad y soporte

Cloudflare Pages → nuevo proyecto `postpop-game` subiendo la carpeta `docs/`
(contiene `privacy/`, `support/`, `delete-account/` y `app-ads.txt`). Si Cloudflare da otra
dirección, cámbiala en `fastlane/metadata/*/privacy_url.txt`,
`support_url.txt` y `.github/workflows/ios-metadata.yml`.

## 6. Antes de publicar

Rellena las etiquetas de privacidad de ambas tiendas (anuncios, compras,
analítica opcional, notificaciones), clasificación por edades y prueba en un
iPhone y un Android reales desde TestFlight y prueba interna.
