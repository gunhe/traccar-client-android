#!/usr/bin/env bash
set -euo pipefail

WORKDIR="${WORKDIR:-/workspace}"
DEFAULT_TASK="assembleRegularDebug"
GRADLE_BIN="${GRADLE_BIN:-/opt/gradle/bin/gradle}"

if [ ! -f "${WORKDIR}/gradlew" ]; then
    echo "error: gradlew was not found in ${WORKDIR}" >&2
    echo "mount this repository into ${WORKDIR} when starting the container" >&2
    exit 1
fi

cd "${WORKDIR}"

TASK="${DEFAULT_TASK}"
if [ "$#" -gt 0 ] && [[ "${1}" != -* ]]; then
    TASK="${1}"
    shift
fi

GRADLE_PROPS=()
if [ -n "${ANDROID_COMPILE_SDK:-}" ]; then
    GRADLE_PROPS+=("-Pandroid.compileSdk=${ANDROID_COMPILE_SDK}")
fi
if [ -n "${ANDROID_TARGET_SDK:-}" ]; then
    GRADLE_PROPS+=("-Pandroid.targetSdk=${ANDROID_TARGET_SDK}")
fi
if [ -n "${ANDROID_BUILD_TOOLS:-}" ]; then
    GRADLE_PROPS+=("-Pandroid.buildToolsVersion=${ANDROID_BUILD_TOOLS}")
fi

"${GRADLE_BIN}" --no-daemon "${TASK}" "${GRADLE_PROPS[@]}" "$@"

echo
echo "APK outputs:"
find app/build/outputs/apk -type f -name "*.apk" | sort
