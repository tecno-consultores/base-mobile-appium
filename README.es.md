Idioma: [English](https://github.com/tecno-consultores/base-mobile-appium/blob/main/README.md) | **Español** (Espejo 1:1)

# sinfallas/base-mobile-appium

[![Descargas de Docker](https://img.shields.io/docker/pulls/sinfallas/base-mobile-appium?style=flat&logo=docker&color=blue)](https://hub.docker.com/r/sinfallas/base-mobile-appium)
[![Tamaño de Imagen](https://img.shields.io/docker/image-size/sinfallas/base-mobile-appium/latest?style=flat&logo=docker)](https://hub.docker.com/r/sinfallas/base-mobile-appium)
[![Multi-Arch](https://img.shields.io/badge/Arch-linux%2Famd64%20%7C%20linux%2Farm64-informational)](https://hub.docker.com/r/sinfallas/base-mobile-appium)
[![Licencia: GPL-2.0-only](https://img.shields.io/badge/License-GPL--2.0--only-blue.svg)](https://github.com/tecno-consultores/base-mobile-appium/blob/main/LICENSE)
[![QA-11X Rule Zero](https://img.shields.io/badge/QA--11X-Non--Root%20%7C%20Offline--Ready-0db7ed)](https://github.com/tecno-consultores/qa-11x)

## 1. Propósito y Resumen Técnico

`sinfallas/base-mobile-appium` es una imagen base Docker endurecida, no-root (`10001:10001`) y multi-arquitectura (`linux/amd64`, `linux/arm64`) diseñada como **Runner W3C y Puente de Drivers Appium 4** para el estándar **QA-11X** (sin emulador QEMU/KVM Android embebido). `npm` se elimina de la imagen final para evitar CVEs en sus dependencias embebidas y `npm-shield.sh` bloquea cualquier invocación de `npm`; utiliza `pnpm` o las herramientas prehorneadas en `/opt/qa11x`.

## 2. Tags y Arquitecturas Soportadas

| Tag | Runtime / SDK | Arquitecturas | Notas / Canal |
| :--- | :--- | :--- | :--- |
| `latest`, `26` | Node.js `26` (`slim`) + OpenJDK `21` + Android SDK `35` + Appium `4.x` + WDIO `v9` | `linux/amd64`, `linux/arm64` | Runner móvil canónico QA-11X |

## 3. Toolchain Prehorneado

* **Runtime:** Node.js `26` (`slim`), `pnpm`, `TypeScript` (`tsc`) y `npm-shield.sh`.
* **Java y Android SDK:** OpenJDK `21` Headless JRE, `platform-tools` (`adb`), `build-tools;36.0.0` (`aapt2`, `apksigner`, `zipalign`), `platforms;android-36` (Command-Line Tools `17093898`, binarios nativos ARM64 de Debian en `linux/arm64`).
* **W3C Móvil y Screenplay:** Appium `4.x` con drivers preinstalados (`uiautomator2`, `xcuitest`) bajo `APPIUM_HOME=/opt/appium-home` y `appium-wrapper.sh`.
* **Runner y Cadena de Suministro:** WebdriverIO `v9`, compilación determinista con `qa11x-tools/package-lock.json`, herramientas Android verificadas por SHA-256 y SBOM CycloneDX (`/opt/qa11x/sbom.cdx.json`).

## 4. Variables de Entorno, Permisos y HEALTHCHECK

| Configuración | Valor por Defecto | Descripción |
| :--- | :--- | :--- |
| `USER` | `10001:10001` (`appuser`) | Ejecución no-root compatible con `-u "$(id -u):$(id -g)"` |
| `HOME` / `ANDROID_USER_HOME` | `/tmp` / `/tmp/.android` | Rutas temporales compatibles con `--read-only` |
| `JAVA_HOME` / `ANDROID_HOME` | `/opt/java/openjdk` / `/opt/android-sdk` | Rutas SDK preconfiguradas |
| `APPIUM_HOME` / `QA11X_GLOBAL_DIR` | `/opt/appium-home` / `/opt/qa11x` | Drivers Appium y paquetes WDIO prehorneados |
| `HEALTHCHECK` | `appium --version` y `adb version` | Intervalo `30s`, timeout `10s`, reintentos `3` |

## 5. Uso Rápido (`docker run` y `docker-compose.yml`)

### Ejecución Offline Air-Gapped (`--network none --read-only`)

```bash
docker run --rm --restart=no --network none --read-only \
  --tmpfs /tmp:rw,exec,nosuid,nodev \
  -u "$(id -u):$(id -g)" \
  -e HOME=/tmp \
  -v "$(pwd):/app:ro" \
  -w /app \
  sinfallas/base-mobile-appium:26 \
  bash -euo pipefail -c '
    appium driver list --installed --json
    tsc --strict --noEmit tests/mobile_screenplay.spec.ts
    node --test tests/mobile_screenplay.spec.ts
  '
```

## 6. Compilación Local, Validación (`example/`) y Auditoría Trivy

Orquestado mediante `docker-bake.hcl` (`validate` + `release`) y `./build.sh`:

```bash
# Previsualizar plan Bake y auditar IaC de Dockerfile26
./build.sh --print
./build.sh --check

# Compilar en local, ejecutar pruebas smoke read-only + prueba negativa tsc + Trivy, etiquetar :26 y :latest
./build.sh --local

# Validar sin sobrescribir etiquetas locales
./build.sh --validate-only

# Verificar ejecución linux/arm64 (incluyendo adb/aapt2/zipalign nativos ARM64)
./build.sh --arm64-check

# Ejecutar escaneo Trivy pinneado directamente
docker run --rm --restart=no \
  -v /var/run/docker.sock:/var/run/docker.sock:ro \
  -v qa11x_trivy_cache:/root/.cache/trivy \
  aquasec/trivy:0.76.2@sha256:8f6bb947dbc528902e11f2f5be52f7b519f6a39d5d148f41166f2040499768fb \
  image --severity HIGH,CRITICAL --ignore-unfixed --exit-code 1 sinfallas/base-mobile-appium:26
```

## 7. Código Fuente, Soporte, Autor y Licencia

* **Repositorio GitHub:** [https://github.com/tecno-consultores/base-mobile-appium](https://github.com/tecno-consultores/base-mobile-appium)
* **Docker Hub:** [https://hub.docker.com/r/sinfallas/base-mobile-appium](https://hub.docker.com/r/sinfallas/base-mobile-appium)
* **QA-11X Blueprints:** [https://github.com/tecno-consultores/qa-11x](https://github.com/tecno-consultores/qa-11x)
* **Autor:** Copyright (C) 2026 Jesus Palencia `<sinfallas@gmail.com>` (Creado en Tecno Consultores)
* **Licencia:** [GNU General Public License v2.0 only (GPL-2.0-only)](https://github.com/tecno-consultores/base-mobile-appium/blob/main/LICENSE)
