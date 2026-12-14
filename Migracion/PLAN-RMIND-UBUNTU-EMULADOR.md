# Plan reconstruido: Rmind en Ubuntu + emulador Android + prueba de la app

> Reconstruido el 2026-12-13 desde `PLAN.md` (§4, §8, §10-11), `RESUMEN-IMPLEMENTACION-UBUNTU.md`
> y el rescate `sesion-tema-win11-rescatada.md` / `rescate-texto-sesiones-dic.txt`.
> La conversación original (sesiones dic-11/12 en Ubuntu) se perdió en el accidente de la DB
> del 2026-12-13; este documento la sustituye como registro.
>
> Decisión vigente (2026-12-13, sesión `tema-win11`): **Android Studio no se instala**.
> El emulador va por cmdline-tools mínimo. Si esa decisión cambia, la fase 2 se sustituye
> por la instalación de Android Studio en `/opt`.
>
> Estado 2026-12-14: fases 1–5 ejecutadas (Java 17, SDK mínimo, AVD
> `rmind_api35`, `npm ci`, pruebas web y nativa). Se conserva como runbook.

## 1. Estado verificado en esta máquina (2026-12-13)

| Pieza | Estado |
|---|---|
| Rmind en Ubuntu (`~/proyectos/revelaciones-mentales/rmind-app/Rmind`) | Código sí; `node_modules` **no** (excluido en la migración, como planeó el §10.2) |
| `package-lock.json`, `google-services.json`, `.env.local` | Presentes |
| `android/` | Copia de Windows presente; sin `local.properties`; sin `app/build`; `gradlew` con permiso 755 |
| Java | **No instalado** (`java: orden no encontrada`) |
| Android SDK / emulador / AVDs | **No instalados**; sin `ANDROID_HOME` |
| KVM | `/dev/kvm` existe (VT-x activo); usuario **fuera** de grupos `kvm`/`input`/`libvirt` (acceso solo por ACL) |
| Node | v22.24.0 / npm 10.9.9 OK |
| Disco `/` | 118 GB total, 60 GB libres · RAM 14 GiB |

Presupuesto del PLAN §4 para esta fase: Android Studio+SDK ~8 GB y AVDs (máx. 2) ~18 GB.
Sin Android Studio, el SDK mínimo + 1 AVD entra de sobra en los 60 GB libres.

## 2. Fase 1 — Sistema (PLAN §8)

```bash
sudo apt install openjdk-17-jdk qemu-kvm libvirt-daemon-system
sudo usermod -aG kvm,input,libvirt $USER   # cerrar sesión y volver a entrar
echo 'KERNEL=="kvm", GROUP="kvm", MODE="0666"' | sudo tee /etc/udev/rules.d/99-kvm-android.rules
```

Verificación: `id -nG` muestra `kvm`; `java -version` → 17; `egrep -c '(vmx|svm)' /proc/cpuinfo` ≥ 1.

## 3. Fase 2 — Android SDK mínimo + AVD x86_64 con KVM

```bash
mkdir -p ~/Android/Sdk/cmdline-tools && cd ~/Android/Sdk/cmdline-tools
unzip <commandlinetools-linux-latest.zip>   # de https://developer.android.com/studio#command-tools
mv cmdline-tools latest
export ANDROID_HOME=~/Android/Sdk
export PATH=$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/platform-tools:$ANDROID_HOME/emulator:$PATH
sdkmanager --licenses
sdkmanager "platform-tools" "platforms;android-35" "build-tools;35.0.0" "emulator" \
           "system-images;android-35;google_apis;x86_64"
avdmanager create avd -n rmind_api35 -k "system-images;android-35;google_apis;x86_64"
```

Notas:

- Expo SDK 54 / RN 0.81 usa compileSdk/targetSdk 35 (lo inyecta `expo-root-project`).
  Confirmar con `npx expo doctor` tras la fase 3 y ajustar `platforms;android-XX` si difiere.
- Persistir `ANDROID_HOME` y el `PATH` en `~/.bashrc` (o `~/.profile`) al final de la fase.
- Un solo AVD (`rmind_api35`) para no duplicar los ~9 GB por imagen. Equivalente al
  `Small_Phone` que se usaba en Windows, con `-no-snapshot-load` al arrancar.

## 4. Fase 3 — Dependencias de Rmind en Linux

La copia de Ubuntu es ext4 nativo (modelo híbrido del PLAN §11): `node_modules` de Windows
no sirve en Linux (binarios `.node`/shims), se recrea aquí.

```bash
cd ~/proyectos/revelaciones-mentales/rmind-app/Rmind
npm ci                        # usa package-lock.json; no tocar .env.local ni google-services.json
echo "sdk.dir=$HOME/Android/Sdk" > android/local.properties   # gitignored, nunca commitear
npx tsc --noEmit              # LINT_CMD de .opencode/project.vars.md
```

## 5. Fase 4 — Prueba web-first (sin emulador)

Según `UI_CHECK` de `project.vars.md`, la validación de UI empieza en web:

```bash
npx expo start --web --port 8082
```

Comprobar en `http://localhost:8082`: login Google, onboarding y flujo completo
(6 estados, sesiones 1–3, lecturas). Esto no requiere SDK ni emulador.

## 6. Fase 5 — Prueba nativa en emulador

Solo cuando la validación requiera nativo (edge-to-edge, splash/status bar, módulos
que el navegador no muestra):

```bash
emulator -avd rmind_api35 -no-snapshot-load -no-boot-anim
npm run android               # RUN_CMD oficial = expo run:android
```

Validar: splash → login → Home → tema → sesión (1–3) → cierre. Primera compilación
Gradle lenta (descarga dependencias); siguientes rápidas con caché.

## 7. Alternativa descartada (decisión 2026-12-13)

Instalar Android Studio completo: innecesario para compilar/correr el emulador con Expo,
consume más disco/RAM (16 GB ya tensionados) y reintroduce el IDE que se decidió no migrar.
Reconsiderar solo si se necesitan Device Manager visual o creación de AVDs desde GUI.

## 8. Riesgos y límites

- RAM 14 GiB: Chrome con ~50 pestañas + emulador + Metro tensionan; cerrar Chrome antes de la fase 5.
- Disco: 1 AVD ≈ 8–10 GB + imagen x86_64 ~2 GB; con 60 GB libres hay margen, pero no crear más AVDs sin vigilar `df -h`.
- Grupos `kvm` requieren re-login; sin eso, el emulador cae a modo lento (software).
- `android/local.properties` y `~/.android/` son locales: nunca al repo.
- El AVD de Windows (`D:\Android`, 18 GB) **no** se reutiliza en Linux (imagen x86_64 de Windows no aplica tal cual; se crea nuevo).

## 9. Reversión

```bash
# Borrar solo el AVD (recupera ~9 GB):
avdmanager delete avd -n rmind_api35        # o rm -rf ~/.android/avd/rmind_api35.avd ~/.android/avd/rmind_api35.ini
# Borrar todo el SDK:
rm -rf ~/Android/Sdk
```

## 10. Fuentes

- `ubuntu-windows/PLAN.md`: §4 (espacio), §8 (post-instalación KVM), §10.2 (proyectos sin
  `node_modules`), §11 (modelo híbrido ext4 + git).
- `ubuntu-windows/Migracion/RESUMEN-IMPLEMENTACION-UBUNTU.md`: estado §10 (KVM sin grupos, parcial).
- `ubuntu-windows/Migracion/sesion-tema-win11-rescatada.md`: chequeo dic-13 (Studio ausente,
  KVM por ACL) y decisión «no instalar Android Studio».
- `Rmind/.opencode/project.vars.md`: `RUN_CMD`, `LINT_CMD`, `RUN_WEB_CMD`, `UI_CHECK` (web-first).
