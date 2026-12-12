#!/bin/bash
VENDOR="adoptium"

if [[ "$#" -eq 0 ]]; then
  echo "No JVM version set, run with ./pin_toolchain_jvm_version.sh 24..."
  exit
fi

echo ""
echo "Using JVM Version: $1"
printf "Using JVM Vendor:  $VENDOR\n\n"
./gradlew updateDaemonJvm --jvm-version="$1" --jvm-vendor="$VENDOR"

