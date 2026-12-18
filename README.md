Language: **English** (Canonical) | [Español](https://github.com/tecno-consultores/base-mobile-appium/blob/main/README.es.md)

# sinfallas/base-mobile-appium

[![Docker Pulls](https://img.shields.io/docker/pulls/sinfallas/base-mobile-appium?style=flat&logo=docker&color=blue)](https://hub.docker.com/r/sinfallas/base-mobile-appium)
[![Image Size](https://img.shields.io/docker/image-size/sinfallas/base-mobile-appium/latest?style=flat&logo=docker)](https://hub.docker.com/r/sinfallas/base-mobile-appium)
[![Multi-Arch](https://img.shields.io/badge/Arch-linux%2Famd64%20%7C%20linux%2Farm64-informational)](https://hub.docker.com/r/sinfallas/base-mobile-appium)
[![License: GPL-2.0-only](https://img.shields.io/badge/License-GPL--2.0--only-blue.svg)](https://github.com/tecno-consultores/base-mobile-appium/blob/main/LICENSE)
[![QA-11X Rule Zero](https://img.shields.io/badge/QA--11X-Non--Root%20%7C%20Offline--Ready-0db7ed)](https://github.com/tecno-consultores/qa-11x)

## 1. Purpose and Technical Summary

`sinfallas/base-mobile-appium` is a hardened, non-root (`10001:10001`), multi-architecture (`linux/amd64`, `linux/arm64`) **Mobile QA W3C Runner & Appium 4 Driver Bridge** for the **QA-11X** standard (designed without an embedded QEMU/KVM Android emulator). Bundled `npm` is removed from the final image to eliminate its bundled dependency CVEs, and `npm-shield.sh` blocks all `npm` invocations; use `pnpm` or pre-baked tooling in `/opt/qa11x`.

## 2. Supported Tags and Architectures

| Tag | Runtime / SDK | Architectures | Notes / Channel |
| :--- | :--- | :--- | :--- |
| `latest`, `26` | Node.js `26` (`slim`) + OpenJDK `21` + Android SDK `35` + Appium `4.x` + WDIO `v9` | `linux/amd64`, `linux/arm64` | Canonical QA-11X mobile runner |

## 3. Pre-Baked Toolchain

* **Runtime:** Node.js `26` (`slim`), `pnpm`, `TypeScript` (`tsc`), and `npm-shield.sh`.
* **Java & Android SDK:** OpenJDK `21` Headless JRE, `platform-tools` (`adb`), `build-tools;36.0.0` (`aapt2`, `apksigner`, `zipalign`), `platforms;android-36` (Command-Line Tools `17093898`, native Debian ARM64 binaries on `linux/arm64`).
* **Mobile W3C & Screenplay:** Appium `4.x` with preinstalled drivers (`uiautomator2`, `xcuitest`) under `APPIUM_HOME=/opt/appium-home` and `appium-wrapper.sh`.
* **Test Runner & Supply Chain:** WebdriverIO `v9` (`webdriverio`, `@wdio/cli`, `@wdio/local-runner`, `@wdio/mocha-framework`, `@wdio/spec-reporter`, `@wdio/appium-service`, `@wdio/allure-reporter`), lockfile-pinned build (`qa11x-tools/package-lock.json`), SHA-256 verified Android CLI tools, and CycloneDX SBOM (`/opt/qa11x/sbom.cdx.json`).

## 4. Environment Variables, Permissions, and HEALTHCHECK

| Setting | Default Value | Description |
| :--- | :--- | :--- |
| `USER` | `10001:10001` (`appuser`) | Non-root runner; compatible with `-u "$(id -u):$(id -g)"` |
| `HOME` / `ANDROID_USER_HOME` | `/tmp` / `/tmp/.android` | Read-only root filesystem safe temporary paths |
| `JAVA_HOME` / `ANDROID_HOME` | `/opt/java/openjdk` / `/opt/android-sdk` | Pre-configured SDK paths |
| `APPIUM_HOME` / `QA11X_GLOBAL_DIR` | `/opt/appium-home` / `/opt/qa11x` | Pre-baked Appium drivers and WDIO packages |
| `HEALTHCHECK` | `appium --version` and `adb version` | Interval `30s`, timeout `10s`, retries `3` |

## 5. Quickstart (`docker run` and `docker-compose.yml`)

### Air-Gapped W3C Typecheck and Screenplay Execution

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

### Minimal `docker-compose.yml` Service

```yaml
services:
  mobile-qa:
    image: sinfallas/base-mobile-appium:26
    restart: "no"
    read_only: true
    cap_drop:
      - ALL
    security_opt:
      - no-new-privileges:true
    tmpfs:
      - /tmp:rw,exec,nosuid,nodev
    environment:
      HOME: /tmp
      TZ: ${TZ:-UTC}
    volumes:
      - .:/app:ro
    working_dir: /app
```

## 6. Local Build, Validation (`example/`), and Trivy Audit

Orchestrated via `docker-bake.hcl` (`validate` + `release`) and `./build.sh`:

```bash
# Preview resolved Bake plan and audit Dockerfile26 IaC
./build.sh --print
./build.sh --check

# Build locally, run air-gapped read-only smoke + negative tsc check + Trivy, tag :26 and :latest
./build.sh --local

# Validate without overwriting local tags
./build.sh --validate-only

# Verify linux/arm64 execution (including native ARM64 adb/aapt2/zipalign)
./build.sh --arm64-check

# Run pinned Trivy vulnerability scan directly
docker run --rm --restart=no \
  -v /var/run/docker.sock:/var/run/docker.sock:ro \
  -v qa11x_trivy_cache:/root/.cache/trivy \
  aquasec/trivy:0.76.2@sha256:8f6bb947dbc528902e11f2f5be52f7b519f6a39d5d148f41166f2040499768fb \
  image --severity HIGH,CRITICAL --ignore-unfixed --exit-code 1 sinfallas/base-mobile-appium:26
```

## 7. Source Code, Support, Author, and License

* **GitHub Repository:** [https://github.com/tecno-consultores/base-mobile-appium](https://github.com/tecno-consultores/base-mobile-appium)
* **Docker Hub:** [https://hub.docker.com/r/sinfallas/base-mobile-appium](https://hub.docker.com/r/sinfallas/base-mobile-appium)
* **QA-11X Blueprints:** [https://github.com/tecno-consultores/qa-11x](https://github.com/tecno-consultores/qa-11x)
* **Author:** Copyright (C) 2026 Jesus Palencia `<sinfallas@gmail.com>` (Creado en Tecno Consultores)
* **License:** [GNU General Public License v2.0 only (GPL-2.0-only)](https://github.com/tecno-consultores/base-mobile-appium/blob/main/LICENSE)
