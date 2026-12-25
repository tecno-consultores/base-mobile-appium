# sinfallas/base-mobile-appium

[![Docker Pulls](https://img.shields.io/docker/pulls/sinfallas/base-mobile-appium?style=flat&logo=docker&color=blue)](https://hub.docker.com/r/sinfallas/base-mobile-appium)
[![Multi-Arch](https://img.shields.io/badge/Arch-linux%2Famd64%20%7C%20linux%2Farm64-informational)](https://hub.docker.com/r/sinfallas/base-mobile-appium)
[![Non-Root](https://img.shields.io/badge/User-10001%3A10001%20non--root-brightgreen)](https://hub.docker.com/r/sinfallas/base-mobile-appium)
[![License: GPL-2.0-only](https://img.shields.io/badge/License-GPL--2.0--only-blue.svg)](https://github.com/tecno-consultores/base-mobile-appium/blob/main/LICENSE)
[![Docs](https://img.shields.io/badge/Docs-EN%20%7C%20ES-0db7ed)](https://docs-11x.tecnoconsultores.net/qa-11x/docker-images/)

A ready-to-use, non-root, multi-architecture **Mobile QA & Appium 4** container image preloaded with **Node.js `26`**, **`pnpm`**, **TypeScript**, **OpenJDK `21`**, **Android SDK `36`** (`adb`, `aapt2`, `apksigner`, `zipalign`), **Appium `4.x`** (`uiautomator2` + `xcuitest` drivers), and **WebdriverIO `v9`** — designed as a lightweight W3C test runner and driver bridge without an embedded QEMU/KVM emulator.

**Works 100% standalone** against a local ADB device, an external Android emulator, or a cloud/self-hosted device farm. It is also used as an official mobile QA image by the [QA-11X](https://docs-11x.tecnoconsultores.net/qa-11x/) ecosystem, though **no QA-11X setup is required**.

---

## Quick Start (Standalone Usage)

### 1. Run TypeScript / WebdriverIO mobile tests against your project

```bash
docker run --rm \
  -u "$(id -u):$(id -g)" \
  -e HOME=/tmp \
  -v "$(pwd):/app" \
  -w /app \
  sinfallas/base-mobile-appium:latest \
  bash -euo pipefail -c "appium driver list --installed --json && tsc --noEmit && pnpm exec wdio run wdio.conf.ts"
```

### 2. Optional: Offline typecheck & unit/contract verification (`--network none --read-only`)

```bash
docker run --rm --restart=no --network none --read-only \
  --cap-drop=ALL --security-opt=no-new-privileges:true \
  --tmpfs /tmp:rw,exec,nosuid,nodev \
  -u "$(id -u):$(id -g)" \
  -e HOME=/tmp \
  -v "$(pwd):/app:ro" \
  -w /app \
  sinfallas/base-mobile-appium:26 \
  bash -euo pipefail -c "tsc --strict --noEmit tests/mobile.spec.ts && node --test tests/mobile.spec.ts"
```

> **Note:** Bundled `npm` is removed to eliminate embedded CVEs (`npm-shield.sh` guides calls to `pnpm`). Use `pnpm` or the pre-baked tools in `/opt/qa11x`.

---

## Supported Tags & Architectures

| Tag | Runtime & SDK | Architectures | Channel |
| :--- | :--- | :--- | :--- |
| `latest`, `26` | Node.js `26` (`slim`) + OpenJDK `21` + Android SDK `36` + Appium `4.x` + WDIO `v9` | `linux/amd64`, `linux/arm64` | Current default |

---

## What's Included

- **Runtime & Package Manager:** Node.js `26` (`slim`), `pnpm`, TypeScript (`tsc`), `npm-shield.sh`.
- **Android SDK & Java:** OpenJDK `21` headless JRE, Android `platform-tools` (`adb`), `build-tools;36.0.0` (`aapt2`, `apksigner`, `zipalign`), `platforms;android-36` (native ARM64 binaries on `linux/arm64`).
- **Appium & WebdriverIO:** Appium `4.x` with preinstalled `uiautomator2` and `xcuitest` drivers (`APPIUM_HOME=/opt/appium-home`), `appium-wrapper.sh`, WebdriverIO `v9` (`@wdio/cli`, `@wdio/local-runner`, `@wdio/mocha-framework`, `@wdio/spec-reporter`, `@wdio/appium-service`, `@wdio/allure-reporter`), plus a bundled CycloneDX SBOM (`/opt/qa11x/sbom.cdx.json`).
- **Container Defaults:** `USER 10001:10001` (`appuser`), `WORKDIR /app`, `HOME=/tmp`, `ANDROID_USER_HOME=/tmp/.android`, `JAVA_HOME=/opt/java/openjdk`, `ANDROID_HOME=/opt/android-sdk`.

---

## Documentation, Source & Support

- **Full Standalone Guide, CI/CD & Compose Recipes:** [English](https://docs-11x.tecnoconsultores.net/qa-11x/docker-images/) · [Español](https://docs-11x.tecnoconsultores.net/es/qa-11x/docker-images/)
- **Docker Troubleshooting (UID/GID, caches & read-only tips):** [docs-11x.tecnoconsultores.net/qa-11x/docker-troubleshooting/](https://docs-11x.tecnoconsultores.net/qa-11x/docker-troubleshooting/)
- **Source Code, Dockerfile & Local Build Guide:** [github.com/tecno-consultores/base-mobile-appium](https://github.com/tecno-consultores/base-mobile-appium)
- **License:** [GPL-2.0-only](https://github.com/tecno-consultores/base-mobile-appium/blob/main/LICENSE) — Copyright (C) 2026 Jesus Palencia (Tecno Consultores)
