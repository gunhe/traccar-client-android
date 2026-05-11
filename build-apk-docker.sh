#!/usr/bin/env bash
set -euo pipefail

IMAGE_NAME="${IMAGE_NAME:-traccar-android-builder}"
DEFAULT_TASK="assembleRegularDebug"
TASK="${DEFAULT_TASK}"
CACHE_DIR="${HOME}/.gradle-docker/traccar-client-android"
USE_HOST_GRADLE_CACHE="${USE_HOST_GRADLE_CACHE:-0}"
ANDROID_COMPILE_SDK="${ANDROID_COMPILE_SDK:-35}"
ANDROID_TARGET_SDK="${ANDROID_TARGET_SDK:-35}"
ANDROID_BUILD_TOOLS="${ANDROID_BUILD_TOOLS:-35.0.0}"
GRADLE_VERSION="${GRADLE_VERSION:-8.11.1}"
ANDROID_INSTALL_MISSING="${ANDROID_INSTALL_MISSING:-0}"
JDK_ARCHIVE="${JDK_ARCHIVE:-jdk-17.0.12_linux-x64_bin.tar.gz}"
GRADLE_ARCHIVE="${GRADLE_ARCHIVE:-gradle-${GRADLE_VERSION}-bin.zip}"
ANDROID_CMDLINE_TOOLS_ARCHIVE="${ANDROID_CMDLINE_TOOLS_ARCHIVE:-commandlinetools-linux-10406996_latest.zip}"
ANDROID_PLATFORM_TOOLS_ARCHIVE="${ANDROID_PLATFORM_TOOLS_ARCHIVE:-platform-tools_r35.0.0-linux.zip}"
ANDROID_PLATFORM_ARCHIVE="${ANDROID_PLATFORM_ARCHIVE:-platform-35_r02.zip}"
ANDROID_BUILD_TOOLS_ARCHIVE="${ANDROID_BUILD_TOOLS_ARCHIVE:-build-tools_r35_linux.zip}"
HTTP_PROXY_VALUE="${HTTP_PROXY:-${http_proxy:-}}"
HTTPS_PROXY_VALUE="${HTTPS_PROXY:-${https_proxy:-${HTTP_PROXY_VALUE}}}"
NO_PROXY_VALUE="${NO_PROXY:-${no_proxy:-}}"

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
DEPEND_DIR="${ROOT_DIR}/depend"

if [ "${USE_HOST_GRADLE_CACHE}" = "1" ]; then
    mkdir -p "${CACHE_DIR}"
fi

REQUIRED_ARCHIVES=(
    "${JDK_ARCHIVE}"
    "${GRADLE_ARCHIVE}"
    "${ANDROID_CMDLINE_TOOLS_ARCHIVE}"
    "${ANDROID_PLATFORM_TOOLS_ARCHIVE}"
    "${ANDROID_PLATFORM_ARCHIVE}"
    "${ANDROID_BUILD_TOOLS_ARCHIVE}"
)

for archive in "${REQUIRED_ARCHIVES[@]}"; do
    if [ ! -f "${DEPEND_DIR}/${archive}" ]; then
        echo "error: missing dependency archive: depend/${archive}" >&2
        exit 1
    fi
done

if [ "$#" -gt 0 ] && [[ "${1}" != -* ]]; then
    TASK="${1}"
    shift
fi

BUILD_PROXY_ARGS=()
RUN_PROXY_ARGS=()
RUN_VOLUME_ARGS=(
    -v "${ROOT_DIR}:/workspace"
)
GRADLE_USER_HOME_IN_CONTAINER="/tmp/gradle-home"

if [ -n "${HTTP_PROXY_VALUE}" ]; then
    BUILD_PROXY_ARGS+=(--build-arg "http_proxy=${HTTP_PROXY_VALUE}" --build-arg "HTTP_PROXY=${HTTP_PROXY_VALUE}")
    RUN_PROXY_ARGS+=(-e "http_proxy=${HTTP_PROXY_VALUE}" -e "HTTP_PROXY=${HTTP_PROXY_VALUE}")
fi

if [ -n "${HTTPS_PROXY_VALUE}" ]; then
    BUILD_PROXY_ARGS+=(--build-arg "https_proxy=${HTTPS_PROXY_VALUE}" --build-arg "HTTPS_PROXY=${HTTPS_PROXY_VALUE}")
    RUN_PROXY_ARGS+=(-e "https_proxy=${HTTPS_PROXY_VALUE}" -e "HTTPS_PROXY=${HTTPS_PROXY_VALUE}")
fi

if [ -n "${NO_PROXY_VALUE}" ]; then
    BUILD_PROXY_ARGS+=(--build-arg "no_proxy=${NO_PROXY_VALUE}" --build-arg "NO_PROXY=${NO_PROXY_VALUE}")
    RUN_PROXY_ARGS+=(-e "no_proxy=${NO_PROXY_VALUE}" -e "NO_PROXY=${NO_PROXY_VALUE}")
fi

if [ "${USE_HOST_GRADLE_CACHE}" = "1" ]; then
    RUN_VOLUME_ARGS+=(-v "${CACHE_DIR}:${GRADLE_USER_HOME_IN_CONTAINER}")
fi

docker build \
    "${BUILD_PROXY_ARGS[@]}" \
    --build-arg GRADLE_VERSION="${GRADLE_VERSION}" \
    --build-arg JDK_ARCHIVE="${JDK_ARCHIVE}" \
    --build-arg GRADLE_ARCHIVE="${GRADLE_ARCHIVE}" \
    --build-arg ANDROID_CMDLINE_TOOLS_ARCHIVE="${ANDROID_CMDLINE_TOOLS_ARCHIVE}" \
    --build-arg ANDROID_PLATFORM_TOOLS_ARCHIVE="${ANDROID_PLATFORM_TOOLS_ARCHIVE}" \
    --build-arg ANDROID_PLATFORM_ARCHIVE="${ANDROID_PLATFORM_ARCHIVE}" \
    --build-arg ANDROID_BUILD_TOOLS_ARCHIVE="${ANDROID_BUILD_TOOLS_ARCHIVE}" \
    --build-arg ANDROID_COMPILE_SDK="${ANDROID_COMPILE_SDK}" \
    --build-arg ANDROID_BUILD_TOOLS="${ANDROID_BUILD_TOOLS}" \
    --build-arg ANDROID_INSTALL_MISSING="${ANDROID_INSTALL_MISSING}" \
    -t "${IMAGE_NAME}" \
    "${ROOT_DIR}"

docker run --rm \
    -e GRADLE_USER_HOME="${GRADLE_USER_HOME_IN_CONTAINER}" \
    -e ANDROID_COMPILE_SDK="${ANDROID_COMPILE_SDK}" \
    -e ANDROID_TARGET_SDK="${ANDROID_TARGET_SDK}" \
    -e ANDROID_BUILD_TOOLS="${ANDROID_BUILD_TOOLS}" \
    "${RUN_PROXY_ARGS[@]}" \
    "${RUN_VOLUME_ARGS[@]}" \
    "${IMAGE_NAME}" \
    "${TASK}" \
    "$@"
