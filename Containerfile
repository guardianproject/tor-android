FROM containers.torproject.org/tpo/tpa/base-images/golang:trixie

ENV JAVA_HOME=/usr/lib/jvm/java-21-openjdk-amd64 \
    ANDROID_HOME="${PWD}/android-home" \
    ANDROID_COMPILE_SDK="37.2" \
    ANDROID_BUILD_TOOLS="36.0.0" \
    ANDROID_CLT="15859902" \
    ANDROID_CLT_SHA256="4e4c464f145a7512b57d088ac6c278c03c9eea610886b35a5e0804e74eedf583" \
    ANDROID_NDK_VERSION="30.0.16248370" \
    ANDROID_NDK_SHA256="753611f410d002cfcd3f3dc2ef49aad532089d3180b436c060a90bf0fcb64df2" \
    ANDROID_NDK_RELNAME="r30"

ENV ANDROID_NDK_HOME="${ANDROID_HOME}/ndk/${ANDROID_NDK_VERSION}" \
    LLVM_PREBUILD="${ANDROID_NDK_VERSION}/toolchains/llvm/prebuilt/linux-x86_64/bin"
ENV ANDROID_NDK="${ANDROID_NDK_HOME}"


ENV PATH="${JAVA_HOME}/bin:${ANDROID_NDK}:${ANDROID_HOME}/cmdline-tools/bin/:${PATH}"

# Workaround for a dpkg configuration failure (openjdk-17-jre-headless without manpage directory)
RUN mkdir -p /usr/share/man/man1

RUN DEBIAN_FRONTEND=noninteractive apt-get -qy update && apt-get -yq install \
    autoconf \
    autogen \
    automake \
    autopoint \
    autotools-dev \
    gettext-base \
    gettext \
    git \
    libtool \
    make \
    patch \
    pkg-config \
    g++ \
    uidmap \
    libseccomp-dev \
    libscrypt-dev \
    build-essential \
    ca-certificates \
    po4a \
    libzstd-dev \
    unzip \
    openjdk-21-jdk


# Get Android ndk
RUN install -d $ANDROID_HOME \
    && cd $ANDROID_HOME \
    && curl -s --output ndk.zip https://dl.google.com/android/repository/android-ndk-${ANDROID_NDK_RELNAME}-linux.zip \
    && echo "${ANDROID_NDK_SHA256} ndk.zip" | sha256sum --strict -c - \
    && unzip -qq -d ndk ndk.zip \
    && rm -f ndk.zip \
    && mv ndk/android-ndk-${ANDROID_NDK_RELNAME}/ ndk/${ANDROID_NDK_VERSION}/ \
    && cd ..

# Get Android command line tools
RUN curl -s --output ${ANDROID_HOME}/cmdline-tools.zip https://dl.google.com/android/repository/commandlinetools-linux-${ANDROID_CLT}_latest.zip \
    && cd $ANDROID_HOME \
    && echo "${ANDROID_CLT_SHA256} cmdline-tools.zip" | sha256sum --strict -c - \
    && unzip -qq cmdline-tools.zip -d ${ANDROID_HOME}/ \
    && rm -f cmdline-tools.zip \
    && cd ..

RUN rm -rf ${ANDROID_HOME}/.android

# Accepting licences before using sdkmanager
RUN yes | ${ANDROID_HOME}/cmdline-tools/bin/sdkmanager --sdk_root=${ANDROID_HOME} --licenses \
    && ${ANDROID_HOME}/cmdline-tools/bin/sdkmanager --sdk_root=${ANDROID_HOME} "platforms;android-${ANDROID_COMPILE_SDK}" \
    && ${ANDROID_HOME}/cmdline-tools/bin/sdkmanager --sdk_root=${ANDROID_HOME} "platform-tools" \
    && ${ANDROID_HOME}/cmdline-tools/bin/sdkmanager --sdk_root=${ANDROID_HOME} "build-tools;${ANDROID_BUILD_TOOLS}"
