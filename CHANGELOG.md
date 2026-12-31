# Changelog

All notable changes to `sinfallas/base-mobile-appium` are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2026-12-31

### Added
- Added standalone Docker Hub overview (`DOCKERHUB.md`).

### Fixed
- Added build-only `python3`, `make`, `g++`, `pkg-config`, `libssl-dev`, and `zlib1g-dev` to the multi-stage `node-builder` in `Dockerfile26` so `appium-xcuitest-driver` native addon `appium-ios-tuntap` compiles cleanly on Node `26` without inflating the runtime stage.

### Security
- Added `js-yaml` (`^4.3.3`) and bumped `ws` (`^8.23.4`) npm overrides in `qa11x-tools/package.json`, regenerated `qa11x-tools/package-lock.json`, and rebuilt multi-arch image (`:26`, `:latest`) to resolve `CVE-2026-162278` and `CVE-2026-162250` (`HIGH`) across `/opt/qa11x` and `/opt/appium-home`.
- Added `domutils` (`^4.1.2`) and `parse5` (`^8.1.1`) npm overrides and regenerated `qa11x-tools/package-lock.json` to resolve `CVE-2026-145164`, `CVE-2026-145165`, and `CVE-2026-133245` (`HIGH`).

## [2026-12-18]

### Changed
- Upgraded `ANDROID_CMDLINE_URL` to `commandlinetools-linux-17093898_latest.zip` (SHA-256 verified) and Android SDK to `build-tools;36.0.0` / `platforms;android-36` across `Dockerfile26`, `README.md`, and `README.es.md`.
- Restored executable mode (`+x`) on `build.sh` and `npm-shield.sh`.
- Migrated legacy `changelog` to Keep a Changelog format (`CHANGELOG.md`).

## [2026-12-09]

### Security
- Upgraded to Appium `4` and removed bundled `npm`/`npx` to resolve Trivy `HIGH` CVEs.

## [2026-12-02]

### Security
- Resolved `CVE-2026-137199` (`cross-spawn`) and Trivy `DS-0011` finding.

### Added
- Added `docker-bake.hcl`, `linux/arm64` validation, and dual English/Spanish READMEs (`README.md`, `README.es.md`).

## [2026-11-14]

### Added
- Initial hardened non-root (`10001:10001`) `sinfallas/base-mobile-appium:26` multi-arch (`linux/amd64`, `linux/arm64`) runner with OpenJDK `21`, Android SDK tools, native Debian ARM64 Android binaries, Appium (`uiautomator2`/`xcuitest`), and WebdriverIO `v9`.
