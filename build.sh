#!/usr/bin/env bash
# Made by Sinfallas <sinfallas@gmail.com>
# Licence: GPL-2.0-only

set -euo pipefail

if [[ "$EUID" -eq 0 ]]; then
  printf '\033[0;31mERROR: NO debe ejecutarse como root.\033[0m\n' >&2
  exit 1
fi

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

readonly IMAGE_NAME="sinfallas/base-mobile-appium"
readonly NODE_VERSION="${NODE_VERSION:-26}"
readonly BUILDER_NAME="${BUILDER_NAME:-container-builder}"
readonly PLATFORMS="${PLATFORMS:-linux/arm64,linux/amd64}"
readonly BAKE_FILE="${SCRIPT_DIR}/docker-bake.hcl"
readonly TRIVY_IMAGE="aquasec/trivy:0.76.2@sha256:8f6bb947dbc528902e11f2f5be52f7b519f6a39d5d148f41166f2040499768fb"
readonly TRIVY_DB_REPOS="public.ecr.aws/aquasecurity/trivy-db:2,ghcr.io/aquasecurity/trivy-db:2,mirror.gcr.io/aquasec/trivy-db:2"
readonly TRIVY_JAVA_DB_REPOS="public.ecr.aws/aquasecurity/trivy-java-db:1,ghcr.io/aquasecurity/trivy-java-db:1,mirror.gcr.io/aquasec/trivy-java-db:1"

LOCAL_ONLY=0
VALIDATE_ONLY=0
ARM64_CHECK=0
PRINT_ONLY=0
CHECK_ONLY=0
BAKE_JOBS="${BAKE_JOBS:-2}"

usage() {
  cat <<EOF
Uso: ${BASH_SOURCE[0]} [opciones]

Opciones:
  --local          Compila en plataforma local, valida example/ (positivo + negativo) + Trivy y etiqueta :${NODE_VERSION} y :latest sin publicar.
  --validate-only  Compila y valida example/ + Trivy sin etiquetar ni publicar.
  --arm64-check    Compila y valida linux/arm64 sin publicar.
  --print          Muestra el plan resuelto de docker-bake.hcl y sale.
  --check          Ejecuta docker buildx bake --check y trivy config sobre Dockerfile26.
  -j, --jobs N     Concurrencia máxima de Bake (por defecto: ${BAKE_JOBS}).
  -h, --help       Muestra esta ayuda.
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --local)
      LOCAL_ONLY=1
      shift
      ;;
    --validate-only)
      VALIDATE_ONLY=1
      shift
      ;;
    --arm64-check)
      ARM64_CHECK=1
      shift
      ;;
    --print)
      PRINT_ONLY=1
      shift
      ;;
    --check)
      CHECK_ONLY=1
      shift
      ;;
    -j | --jobs)
      if [[ $# -lt 2 || ! "$2" =~ ^[1-9][0-9]*$ ]]; then
        printf '\033[0;31mERROR: --jobs requiere un entero positivo.\033[0m\n' >&2
        exit 1
      fi
      BAKE_JOBS="$2"
      shift 2
      ;;
    -h | --help)
      usage
      exit 0
      ;;
    *)
      printf '\033[0;31mERROR: Opción desconocida: %s\033[0m\n' "$1" >&2
      usage >&2
      exit 1
      ;;
  esac
done

readonly LOCAL_ONLY VALIDATE_ONLY ARM64_CHECK PRINT_ONLY CHECK_ONLY BAKE_JOBS

case "$(uname -m)" in
  x86_64 | amd64) HOST_PLATFORM="linux/amd64" ;;
  aarch64 | arm64) HOST_PLATFORM="linux/arm64" ;;
  *)
    printf '\033[0;31mERROR: Arquitectura de host no soportada: %s.\033[0m\n' "$(uname -m)" >&2
    exit 1
    ;;
esac
readonly HOST_PLATFORM

CREATED_BUILDER=0
limpiar_recursos_temporales() {
  docker image rm -f "${IMAGE_NAME}:validate-${NODE_VERSION}" "${IMAGE_NAME}:validate-arm64-${NODE_VERSION}" >/dev/null 2>&1 || true
  if [[ "$CREATED_BUILDER" -eq 1 ]]; then
    docker buildx rm -f "$BUILDER_NAME" >/dev/null 2>&1 || true
    CREATED_BUILDER=0
  fi
}
trap limpiar_recursos_temporales EXIT

if ! docker info >/dev/null 2>&1 || ! docker buildx version >/dev/null 2>&1; then
  printf '\033[0;31mERROR: Docker o docker buildx no están disponibles.\033[0m\n' >&2
  exit 1
fi

if [[ ! -f "${SCRIPT_DIR}/Dockerfile26" || ! -f "$BAKE_FILE" || ! -f "${SCRIPT_DIR}/example/package.json" || ! -f "${SCRIPT_DIR}/qa11x-tools/package-lock.json" ]]; then
  printf '\033[0;31mERROR: Faltan Dockerfile26, docker-bake.hcl, example/ o qa11x-tools/package-lock.json en %s.\033[0m\n' "$SCRIPT_DIR" >&2
  exit 1
fi

CURRENT_DATE="${BUILD_DATE:-$(date -u +'%Y-%m-%dT%H:%M:%SZ')}"
readonly CURRENT_DATE

auditar_trivy_config() {
  printf '\033[1;33m==> Auditando Dockerfile26 con Trivy config...\033[0m\n'
  docker run --rm --restart=no --network none \
    -v "${SCRIPT_DIR}:/src:ro" \
    "$TRIVY_IMAGE" config \
    --skip-check-update \
    --file-patterns 'dockerfile:^Dockerfile.*$' \
    --severity HIGH,CRITICAL \
    --exit-code 1 \
    /src
}

if [[ "$PRINT_ONLY" -eq 1 ]]; then
  env IMAGE_NAME="$IMAGE_NAME" NODE_VERSION="$NODE_VERSION" BUILD_DATE="$CURRENT_DATE" HOST_PLATFORM="$HOST_PLATFORM" PLATFORMS="$PLATFORMS" \
    docker buildx bake --file "$BAKE_FILE" --print validate validate-arm64 release
  exit 0
fi

if [[ "$CHECK_ONLY" -eq 1 ]]; then
  env IMAGE_NAME="$IMAGE_NAME" NODE_VERSION="$NODE_VERSION" BUILD_DATE="$CURRENT_DATE" HOST_PLATFORM="$HOST_PLATFORM" PLATFORMS="$PLATFORMS" \
    docker buildx bake --file "$BAKE_FILE" --check validate release
  auditar_trivy_config
  exit 0
fi

asegurar_builder() {
  local platforms_info
  if ! docker buildx inspect "$BUILDER_NAME" >/dev/null 2>&1; then
    docker buildx create --name "$BUILDER_NAME" --driver docker-container --bootstrap >/dev/null
    CREATED_BUILDER=1
  fi
  platforms_info="$(docker buildx inspect --bootstrap "$BUILDER_NAME")"
  if [[ "$platforms_info" != *"linux/arm64"* || "$platforms_info" != *"linux/amd64"* ]]; then
    docker run --privileged --rm tonistiigi/binfmt --install all
    docker buildx inspect --bootstrap "$BUILDER_NAME" >/dev/null
  fi
}

validar_imagen() {
  local test_tag="$1"
  local expected_arch="${2:-}"
  local host_uid host_gid source_label
  host_uid="$(id -u)"
  host_gid="$(id -g)"

  printf '\033[1;33m==> Validando %s en modo no-root, read-only y air-gapped (positivo + negativo)...\033[0m\n' "$test_tag"
  source_label="$(docker image inspect --format '{{index .Config.Labels "org.opencontainers.image.source"}}' "$test_tag")"
  if [[ "$source_label" != "https://github.com/tecno-consultores/base-mobile-appium" ]]; then
    printf '\033[0;31mERROR: Label oci.source inesperado: %s\033[0m\n' "$source_label" >&2
    exit 1
  fi

  docker run --rm --restart=no --network none --read-only \
    --tmpfs /tmp:rw,exec,nosuid,nodev \
    -e "EXPECTED_ARCH=${expected_arch}" \
    "$test_tag" bash -euo pipefail -c '
      [[ "$(id -u)" -eq 10001 ]]
      if [[ -n "${EXPECTED_ARCH}" ]]; then
        [[ "$(uname -m)" == "${EXPECTED_ARCH}" ]]
      fi
      node --version >/dev/null
      pnpm --version >/dev/null
      java -version >/dev/null 2>&1
      adb version >/dev/null
      aapt2 version >/dev/null 2>&1 || [[ -x /usr/local/bin/aapt2 ]]
      apksigner version >/dev/null 2>&1 || [[ -x /usr/local/bin/apksigner ]]
      appium --version >/dev/null
      wdio --version >/dev/null
      tsc --version >/dev/null
      [[ -s /opt/qa11x/sbom.cdx.json ]]
      [[ ! -d /usr/local/lib/node_modules/npm ]]
      if npm install >/dev/null 2>&1; then
        printf "ERROR: npm-shield no bloqueó npm install\n" >&2
        exit 1
      fi
      if npm --version >/dev/null 2>&1; then
        printf "ERROR: npm-shield no bloqueó npm --version\n" >&2
        exit 1
      fi
    '

  docker run --rm --restart=no \
    --network none \
    --read-only \
    --tmpfs /tmp:rw,exec,nosuid,nodev \
    -u "${host_uid}:${host_gid}" \
    -e HOME=/tmp \
    -v "${SCRIPT_DIR}/example:/app:ro" \
    -w /app \
    "$test_tag" \
    bash -euo pipefail -c '
      drivers_json="$(appium driver list --installed --json)"
      node -e "
        const d = JSON.parse(process.argv[1]);
        if (!d.uiautomator2 || !d.xcuitest) {
          console.error(\"Drivers Appium faltantes:\", Object.keys(d));
          process.exit(1);
        }
      " "$drivers_json"
      tsc --strict --noImplicitAny --noUnusedLocals --noUnusedParameters \
        --noImplicitReturns --erasableSyntaxOnly --allowImportingTsExtensions \
        --target ES2023 --module NodeNext --moduleResolution NodeNext \
        --typeRoots /opt/qa11x/node_modules/@types --types node --noEmit smoke.ts
      node --experimental-strip-types smoke.ts | grep -qx "mobile-appium-smoke-ok"

      # Prueba negativa: código TypeScript estrictamente inválido debe fallar tsc --strict
      printf "%s\n" "const badPort: number = \"not-a-number\"; export { badPort };" > /tmp/bad_mobile.ts
      if tsc --strict --noEmit /tmp/bad_mobile.ts >/dev/null 2>&1; then
        printf "ERROR: tsc --strict no rechazó /tmp/bad_mobile.ts\n" >&2
        exit 1
      fi
    '

  printf '\033[1;33m==> Auditando %s con Trivy image (HIGH/CRITICAL = 0)...\033[0m\n' "$test_tag"
  docker run --rm --restart=no \
    -v /var/run/docker.sock:/var/run/docker.sock:ro \
    -v qa11x_trivy_cache:/root/.cache/trivy \
    "$TRIVY_IMAGE" image \
    --db-repository "$TRIVY_DB_REPOS" \
    --java-db-repository "$TRIVY_JAVA_DB_REPOS" \
    --severity HIGH,CRITICAL \
    --ignore-unfixed \
    --exit-code 1 \
    "$test_tag"
}

asegurar_builder
auditar_trivy_config

if [[ "$ARM64_CHECK" -eq 1 ]]; then
  printf '\033[1;34m==> [ARM64] Compilando y validando linux/arm64...\033[0m\n'
  env IMAGE_NAME="$IMAGE_NAME" NODE_VERSION="$NODE_VERSION" BUILD_DATE="$CURRENT_DATE" HOST_PLATFORM="$HOST_PLATFORM" PLATFORMS="$PLATFORMS" \
    docker buildx bake --builder "$BUILDER_NAME" --file "$BAKE_FILE" --jobs "$BAKE_JOBS" validate-arm64
  validar_imagen "${IMAGE_NAME}:validate-arm64-${NODE_VERSION}" "aarch64"
  printf '\033[1;32m✔ Validación linux/arm64 completada con éxito.\033[0m\n'
  exit 0
fi

printf '\033[1;34m==> [1/3] Compilando %s:%s para %s con docker buildx bake...\033[0m\n' "$IMAGE_NAME" "$NODE_VERSION" "$HOST_PLATFORM"
env IMAGE_NAME="$IMAGE_NAME" NODE_VERSION="$NODE_VERSION" BUILD_DATE="$CURRENT_DATE" HOST_PLATFORM="$HOST_PLATFORM" PLATFORMS="$PLATFORMS" \
  docker buildx bake --builder "$BUILDER_NAME" --file "$BAKE_FILE" --jobs "$BAKE_JOBS" validate

printf '\033[1;34m==> [2/3] Validando %s...\033[0m\n' "$IMAGE_NAME"
validar_imagen "${IMAGE_NAME}:validate-${NODE_VERSION}"

if [[ "$LOCAL_ONLY" -eq 1 ]]; then
  docker tag "${IMAGE_NAME}:validate-${NODE_VERSION}" "${IMAGE_NAME}:${NODE_VERSION}"
  docker tag "${IMAGE_NAME}:validate-${NODE_VERSION}" "${IMAGE_NAME}:latest"
  printf '\033[1;32m✔ Imagen local certificada y etiquetada como %s:%s y :latest.\033[0m\n' "$IMAGE_NAME" "$NODE_VERSION"
  exit 0
fi

if [[ "$VALIDATE_ONLY" -eq 1 ]]; then
  printf '\033[1;32m✔ Validación local completada (--validate-only).\033[0m\n'
  exit 0
fi

printf '\033[1;34m==> [2.5/3] Validación previa linux/arm64 antes de publicar...\033[0m\n'
env IMAGE_NAME="$IMAGE_NAME" NODE_VERSION="$NODE_VERSION" BUILD_DATE="$CURRENT_DATE" HOST_PLATFORM="$HOST_PLATFORM" PLATFORMS="$PLATFORMS" \
  docker buildx bake --builder "$BUILDER_NAME" --file "$BAKE_FILE" --jobs "$BAKE_JOBS" validate-arm64
validar_imagen "${IMAGE_NAME}:validate-arm64-${NODE_VERSION}" "aarch64"

printf '\033[1;34m==> [3/3] Publicando %s:%s y :latest multi-arch (%s)...\033[0m\n' "$IMAGE_NAME" "$NODE_VERSION" "$PLATFORMS"
env IMAGE_NAME="$IMAGE_NAME" NODE_VERSION="$NODE_VERSION" BUILD_DATE="$CURRENT_DATE" HOST_PLATFORM="$HOST_PLATFORM" PLATFORMS="$PLATFORMS" \
  docker buildx bake --builder "$BUILDER_NAME" --file "$BAKE_FILE" --jobs "$BAKE_JOBS" --push release

printf '\033[1;32mfinalizado...\033[0m\n'
exit 0
