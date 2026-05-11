FROM ubuntu:22.04

ARG http_proxy
ARG https_proxy
ARG HTTP_PROXY
ARG HTTPS_PROXY
ARG no_proxy
ARG NO_PROXY

ARG GRADLE_VERSION=8.11.1
ARG JDK_ARCHIVE=jdk-17.0.12_linux-x64_bin.tar.gz
ARG GRADLE_ARCHIVE=gradle-8.11.1-bin.zip
ARG ANDROID_CMDLINE_TOOLS_ARCHIVE=commandlinetools-linux-10406996_latest.zip
ARG ANDROID_PLATFORM_TOOLS_ARCHIVE=platform-tools_r35.0.0-linux.zip
ARG ANDROID_PLATFORM_ARCHIVE=platform-35_r02.zip
ARG ANDROID_BUILD_TOOLS_ARCHIVE=build-tools_r35_linux.zip
ARG ANDROID_COMPILE_SDK=35
ARG ANDROID_BUILD_TOOLS=35.0.0
ARG ANDROID_INSTALL_MISSING=0

ENV DEBIAN_FRONTEND=noninteractive
ENV ANDROID_SDK_ROOT=/opt/android-sdk
ENV ANDROID_HOME=/opt/android-sdk
ENV JAVA_HOME=/opt/jdk-17.0.12
ENV GRADLE_HOME=/opt/gradle
ENV GRADLE_USER_HOME=/opt/gradle-home
ENV PATH=/opt/gradle/bin:/opt/android-sdk/cmdline-tools/latest/bin:/opt/android-sdk/platform-tools:/opt/android-sdk/build-tools/${ANDROID_BUILD_TOOLS}:/opt/jdk-17.0.12/bin:${PATH}

RUN apt-get update && apt-get install -y --no-install-recommends \
    bash \
    ca-certificates \
    git \
    libc6-i386 \
    lib32stdc++6 \
    lib32z1 \
    unzip \
    xz-utils \
    && rm -rf /var/lib/apt/lists/*

COPY depend /tmp/depend

RUN set -eux; \
    mkdir -p "${ANDROID_SDK_ROOT}/cmdline-tools" \
        "${ANDROID_SDK_ROOT}/build-tools" \
        "${ANDROID_SDK_ROOT}/licenses" \
        "${ANDROID_SDK_ROOT}/platforms" \
        "${GRADLE_USER_HOME}" \
        /root/.android \
        /tmp/android/platform \
        /tmp/android/build-tools; \
    echo "count=0" > /root/.android/repositories.cfg; \
    tar -xzf "/tmp/depend/${JDK_ARCHIVE}" -C /opt; \
    unzip -q "/tmp/depend/${GRADLE_ARCHIVE}" -d /opt; \
    ln -sfn "/opt/gradle-${GRADLE_VERSION}" "${GRADLE_HOME}"; \
    unzip -q "/tmp/depend/${ANDROID_CMDLINE_TOOLS_ARCHIVE}" -d "${ANDROID_SDK_ROOT}/cmdline-tools"; \
    mv "${ANDROID_SDK_ROOT}/cmdline-tools/cmdline-tools" "${ANDROID_SDK_ROOT}/cmdline-tools/latest"; \
    unzip -q "/tmp/depend/${ANDROID_PLATFORM_TOOLS_ARCHIVE}" -d "${ANDROID_SDK_ROOT}"; \
    unzip -q "/tmp/depend/${ANDROID_PLATFORM_ARCHIVE}" -d /tmp/android/platform; \
    platform_dir="$(find /tmp/android/platform -mindepth 1 -maxdepth 1 -type d | head -n 1)"; \
    mv "${platform_dir}" "${ANDROID_SDK_ROOT}/platforms/android-${ANDROID_COMPILE_SDK}"; \
    unzip -q "/tmp/depend/${ANDROID_BUILD_TOOLS_ARCHIVE}" -d /tmp/android/build-tools; \
    build_tools_dir="$(find /tmp/android/build-tools -mindepth 1 -maxdepth 1 -type d | head -n 1)"; \
    mv "${build_tools_dir}" "${ANDROID_SDK_ROOT}/build-tools/${ANDROID_BUILD_TOOLS}"; \
    printf '%s\n' \
        '24333f8a63b6825ea9c5514f83c2829b004d1fee' \
        'd56f5187479451eabf01fb78af6dfcb131a6481e' \
        > "${ANDROID_SDK_ROOT}/licenses/android-sdk-license"; \
    printf '%s\n' \
        '84831b9409646a918e30573bab4c9c91346d8abd' \
        > "${ANDROID_SDK_ROOT}/licenses/android-sdk-preview-license"; \
    if [ ! -d "${ANDROID_SDK_ROOT}/platforms/android-${ANDROID_COMPILE_SDK}" ] || [ ! -d "${ANDROID_SDK_ROOT}/build-tools/${ANDROID_BUILD_TOOLS}" ]; then \
        if [ "${ANDROID_INSTALL_MISSING}" = "1" ]; then \
            yes | sdkmanager --licenses >/dev/null; \
            sdkmanager "platforms;android-${ANDROID_COMPILE_SDK}" "build-tools;${ANDROID_BUILD_TOOLS}"; \
        else \
            echo "error: missing local Android SDK packages for compileSdk=${ANDROID_COMPILE_SDK} and buildTools=${ANDROID_BUILD_TOOLS}" >&2; \
            echo "check the archive names in depend/ or rebuild with --build-arg ANDROID_INSTALL_MISSING=1" >&2; \
            exit 1; \
        fi; \
    fi; \
    rm -rf /tmp/android /tmp/depend

WORKDIR /workspace

COPY docker/android-build.sh /usr/local/bin/android-build
RUN chmod +x /usr/local/bin/android-build

ENTRYPOINT ["android-build"]
CMD ["assembleRegularDebug"]
