# ClockApp + EXTERNAL BLZ X — proyecto unificado

Un solo proyecto de Xcode: **ClockApp.xcodeproj**, con el proyecto EXTERNAL BLZ X
integrado dentro de la misma app (una sola IPA).

## Qué hace ahora

1. Abres **Reloj mundial** → botón **+** (Agregar ciudad).
2. Tocas **París**.
3. En vez de agregar la ciudad, se abre el proyecto EXTERNAL a pantalla completa:
   primero su **login (KeyAuth)** y después **el mismo orden que ya tiene ese
   proyecto** (onboarding → pestañas / editor de parches / archivos / etc.).
4. El botón **X** arriba a la izquierda te devuelve al reloj.

Todas las demás ciudades siguen funcionando exactamente igual que antes.

## Identificador de la app (bundle id)

El target **ClockApp** (la única app que se instala) lleva el bundle id del
proyecto EXTERNAL:

```
com.apple.mobile.MobileHouseArrest
```

La extensión de las Live Activities se renombró a
`com.apple.mobile.MobileHouseArrest.TimerLiveActivity` porque iOS exige que toda
extensión empiece con el bundle id de su app.

## Cómo está armado

| Target | Qué contiene |
|---|---|
| **ClockApp** (app) | todo el reloj, alarmas, cronómetro, temporizadores + los idiomas y recursos del EXTERNAL + `ClockAppInfo.plist` + `SupportPatch.entitlements` |
| **SupportPatchCore** (framework) | **todo el código del proyecto EXTERNAL sin cambios** (Swift, ObjC y C, su bridging header, su exploit y su login), compilado con Swift 5 e iOS 16 como el original |
| **TimerLiveActivityExtension** | sin cambios (solo se ajustó su bundle id) |

El código del EXTERNAL no se reescribió. Lo único que se tocó fue:

- se quitó el `@main` de su `App.swift` (un binario solo puede tener uno; si no,
  no compila al convivir con ClockApp),
- su `Info.plist` y sus `entitlements` se movieron al nivel de la app (se
  fusionaron, no se perdió ninguna clave),
- su icono de app se renombró dentro del catálogo de imágenes (el icono de la
  app es el del reloj).

El punto de entrada a pantalla completa está en
`SupportPatch/SupportPatchEntry.swift` (`SupportPatchRootView`), que reproduce el
mismo contenido que el `WindowGroup` de la app EXTERNAL.

Las traducciones del EXTERNAL y las del reloj se fusionaron en un solo
`Localizable.strings` (en, es, vi, zh-Hans, pt-BR) para que ambos se vean en su
idioma, sin duplicar el archivo.

## Cómo generar la IPA

### Opción A — GitHub Actions (la más fácil, sin Mac)

El repo ya trae el flujo `.github/workflows/ios-unsigned-ipa.yml`. Sube este
proyecto a un repositorio de GitHub y, al hacer push a `main` (o ejecutarlo a
mano desde la pestaña *Actions*), te descarga el artefacto
`ClockApp-unsigned.ipa`. Esa IPA es **sin firmar**: se instala con tu firma
habitual (ESign, Feather, Sideloadly, AltStore…).

### Opción B — Xcode en un Mac

Abre `ClockApp.xcodeproj`, elige el esquema **ClockApp**, un iPhone conectado y
compila. Para firmar tienes que usar un equipo/perfil que acepte el bundle id
`com.apple.mobile.MobileHouseArrest` y el *App Group*
`group.cc.forcequit.worse-query` que trae el proyecto EXTERNAL (con una cuenta
gratuita eso no se puede registrar; es el mismo requisito que ya tiene el
proyecto EXTERNAL por separado).

## Importante

- Este proyecto **no lo pude compilar aquí**: una app de iOS solo se compila en
  macOS con Xcode. Revisé la estructura del proyecto (referencias, targets,
  recursos, Info.plist y entitlements), pero no puedo garantizar que compile a la
  primera. Si Xcode o GitHub Actions muestran un error, mándamelo y lo corrijo.
- El login del EXTERNAL es KeyAuth: necesita internet y una licencia válida de
  ese proyecto. Sin licencia solo se ve la pantalla de login.
- El EXTERNAL usa el exploit y las APIs privadas de Apple tal como venían; no se
  modificó nada de eso.
