#!/usr/bin/env bash

set -e


# used to apply patches to tor in a reproducible way...
restore_git_config()
{
  if [[ $had_email == yes ]]; then
    git config --local user.email "$old_email"
  else
    git config --local --unset user.email 2>/dev/null || true
  fi

  if [[ $had_name == yes ]]; then
    git config --local user.name "$old_name"
  else
    git config --local --unset user.name 2>/dev/null || true
  fi
}

fetch_submodules()
{
    # make external/tor something you have to add with git add -f
    git config submodule.external/tor.ignore all
    if [ -n "$1" ]; then
        echo "Cleaning repository"
        git reset --hard
        git clean -fdx
        git submodule foreach git reset --hard
        git submodule foreach git clean -fdx
	./gradlew --warning-mode all tor-android-binary:clean
    fi
    echo "Fetching git submodules"
    git submodule sync
    git submodule foreach git submodule sync
    git submodule update --init --recursive
    echo "Applying Guardian Project's c-tor patchset from external/guardian-tor-patches..."
    cd external/tor
    # for reproducible builds, apply git patches as the same username + email
    old_email=$(git config --local --get user.email || true)
    old_name=$(git config --local --get user.name || true)
    had_email=$(git config --local --get user.email >/dev/null 2>&1 && echo yes || echo no)
    had_name=$(git config --local --get user.name >/dev/null 2>&1 && echo yes || echo no)
    git config --local user.email "tor-android@git"
    git config --local user.name "tor-droid-make.sh"
    git am --committer-date-is-author-date --empty=keep ../guardian-tor-patches/*.patch
    restore_git_config
    cd ../..
    echo "Guardian Project patches applied!"
}

# predictable build paths make reproducible builds easier, so this
# tries to find things at likely standard paths
check_android_dependencies()
{
    if [ -d /opt/android-sdk ]; then
	export ANDROID_HOME=/opt/android-sdk
    elif [ ! -e "$ANDROID_HOME" ]; then
        echo "ANDROID_HOME must be set!"
        exit 1
    fi
    export ANDROID_SDK_ROOT="$ANDROID_HOME"

    # openssl wants a var called ANDROID_NDK_HOME
    if [ ! -e "$ANDROID_NDK_HOME" ]; then
	ndkVersion=$(sed -En 's,NDK_REQUIRED_REVISION *:?= *([0-9.]+).*,\1,p' external/Makefile)
	echo "$ANDROID_HOME/ndk/$ndkVersion/source.properties"
	if [ -n "$ANDROID_NDK_ROOT" ]; then
	    export ANDROID_NDK_HOME="$ANDROID_NDK_ROOT"
	elif [ -e "$ANDROID_HOME/ndk/$ndkVersion/source.properties" ]; then
	    export ANDROID_NDK_HOME="$ANDROID_HOME/ndk/$ndkVersion"
	elif [ -e "$ANDROID_HOME/ndk-bundle/source.properties" ]; then
	    export ANDROID_NDK_HOME="$ANDROID_HOME/ndk-bundle"
	else
            echo "ANDROID_NDK_HOME must be set!"
            exit 1
	fi
	export ANDROID_NDK_ROOT=$ANDROID_NDK_HOME
    fi
    echo "Using Android SDK: $ANDROID_HOME"
    echo "Using Android NDK: $ANDROID_NDK_HOME"
}

build_external_dependencies()
{
    check_android_dependencies
    if [ -f external/bin/termux-elf-cleaner ]; then
        make -C external -f build-tools clean
    fi
    make -C external -f build-tools
    for abi in $abis; do
	default_abis=$(echo "$default_abis" | sed -E "s,(\s?)$abi(\s?),\1\2,")
	APP_ABI=$abi make -C external clean
	APP_ABI=$abi make -C external
	binary=external/lib/$abi/libtor.so
	test -e "$binary" || (echo "ERROR $abi missing $binary"; exit 1)
    done
    for abi in $default_abis; do
	echo remove dangling symlink: "$abi"
	rm -f "tor-android-binary/src/main/jniLibs/$abi"
    done
}

build_geoip()
{
    echo "installing geoip android res/raw files"
    mkdir -p tor-android-binary/src/main/res/raw
    cp -fv external/tor/src/config/geoip tor-android-binary/src/main/res/raw
    cp -fv external/tor/src/config/geoip6 tor-android-binary/src/main/res/raw
}

build_app()
{
    echo "Building tor-android"
    build_external_dependencies
    build_geoip
    if [ -z "$1" ] || [ "$1" = "debug" ]; then
        echo "Building debug AAR"
        ./gradlew --warning-mode all tor-android-binary:assembleDebug
    else
        echo "Building release AAR"
        ./gradlew --warning-mode all tor-android-binary:assembleRelease
    fi
}

show_options()
{
    echo "usage: ./tor-droid-make.sh command arguments"
    echo ""
    echo "Commands:"
    echo "          fetch   Fetch git submodules"
    echo "          build   Build the project"
    echo ""
    echo "Options:"
    echo "          -a      ABI(s) to build (default: \"$default_abis\" (excludes \"x86\"))"
    echo "          -b      Build type, it can be release or debug (default: debug)"
    echo "          -c      Clean the repository (Used together with the fetch command)"
    echo ""
    exit
}

option=$1
default_abis="arm64-v8a armeabi-v7a x86_64"

# uncomment to include intel x86 (32 bit
# default_abis="arm64-v8a armeabi-v7a x86_64"
# or run ./tor-droid-make.sh build -a x86 to manually build it
abis=$default_abis
build_type="debug"

if [ -z "$option" ]; then
    show_options
fi
shift

while getopts "a:b:c" opts; do
    case $opts in
        a) abis=${OPTARG:-$abis} ;;
        b) build_type=${OPTARG:-$build_type} ;;
        c) clean=clean ;;
        *) exit 1;;
    esac
done

case "$option" in
    "fetch") fetch_submodules "$clean" ;;
    "build") build_app "$build_type" ;;
    *) show_options ;;
esac
