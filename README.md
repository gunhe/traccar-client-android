# [Traccar Client for Android](https://www.traccar.org/client)

**This repository contains the old version of the app.**

Development has moved to a new repository, where you can find the latest version and ongoing updates:

👉 [https://github.com/traccar/traccar-client](https://github.com/traccar/traccar-client)

No further development will take place here. Please use the new repository for issues, pull requests, and the latest code.

## Docker build

This repository includes a Docker image based on `ubuntu:22.04` that builds the APK from the dependency archives stored in `depend/`.

The Docker build expects these project-aligned archives in `depend/`:

- `jdk-17.0.12_linux-x64_bin.tar.gz`
- `gradle-8.11.1-bin.zip`
- `commandlinetools-linux-10406996_latest.zip`
- `platform-tools_r35.0.0-linux.zip`
- `platform-35_r02.zip`
- `build-tools_r35_linux.zip`

Build the image and the default installable APK (`regularDebug`):

```bash
bash ./build-apk-docker.sh
```

If you need a proxy for Google, GitHub, or Maven downloads, export it before running the script:

```bash
export http_proxy=http://192.168.1.201:1080
export https_proxy=http://192.168.1.201:1080
bash ./build-apk-docker.sh
```

Equivalent manual steps:

```bash
docker build \
  --build-arg GRADLE_VERSION=8.11.1 \
  --build-arg GRADLE_ARCHIVE=gradle-8.11.1-bin.zip \
  --build-arg ANDROID_COMPILE_SDK=35 \
  --build-arg ANDROID_BUILD_TOOLS=35.0.0 \
  -t traccar-android-builder .
```

```bash
docker run --rm \
  -e GRADLE_USER_HOME=/tmp/gradle-home \
  -e ANDROID_COMPILE_SDK=35 \
  -e ANDROID_TARGET_SDK=35 \
  -e ANDROID_BUILD_TOOLS=35.0.0 \
  -v "$PWD":/workspace \
  traccar-android-builder
```

The APK will be generated in:

```text
app/build/outputs/apk/regular/debug/app-regular-debug.apk
```

Build a different Gradle task:

```bash
bash ./build-apk-docker.sh assembleRegularRelease
```

Notes:

- `assembleRegularDebug` is the safest default because the APK is signed with the standard Android debug key and can be installed directly.
- `google` flavor builds require the Firebase config expected by `app/build.gradle`.
- If a required SDK archive is missing from `depend/`, rebuild the image with `ANDROID_INSTALL_MISSING=1` to let `sdkmanager` download the missing package during `docker build`.
- The default script keeps `GRADLE_USER_HOME` inside the container at `/tmp/gradle-home`, which avoids Gradle native-library issues when running as a non-root user.
- If you want to persist the Gradle cache on the host, run with `USE_HOST_GRADLE_CACHE=1`. In some rootless container environments, host-mounted Gradle caches can still prevent Gradle native libraries from loading.
- To install the debug APK on a connected device, use `adb install -r app/build/outputs/apk/regular/debug/app-regular-debug.apk`.
