## 0.4.9.18 - UPCOMING 
- LIB: Update tor to tor-0.4.9.18
- LIB: Update zstd to v1.6.0
- LIB: Update openssl to 3.5.10
- BUG: Fix regression with libevent + openssl 
- ANDROID: Update Android Gradle Plugin to latest release
- ANDROID: Introduce GeoipUtils.kt, package now ships with geoip and geoip6 as R.raw Android resources
- ANDROID: Update gradle wrapper to 9.9.3
- ANDROID: Update to latest Android Gradle Plugin 
- BUILD: Remove fork of bitmold/tor (formerly guardianproject/tor) Instead use canonical tor repo from torproject
- BUILD: Apply GP patches we use onto our fork onto the vanilla tor git clone at build time 
- BUILD: Builds were never proplery parallelized with nprocs, NDK compilation now builds much faster (8 times faster on my machine) 
- BUILD: Remove dependency on Guardian Project's jtorctl library, we now directly build with these java classes and apps using tor-android don't need this dependency
- BUILD: just plain `make` when building while exporting `MAKEFLAGS`. Fixes GH Issue #202
- BUILD: remove obsolete check for 32bit NDK in `external/Makefile`
- MISC: Create .gitlab-ci.yml, Beginning migration off of Guardian Project's GitHub and to gitlab.torproject.org
- MISC: Remove ancient AUTHORS file, which was from Orbot and from 13 years ago

## 0.4.9.17 - November 16, 2026
- Exclude x86 ABI from default builds, we only use it when emulating API 24 devices
- Update to gralde 9.9.1
- Update to tor-0.4.9.17
- Update to zlib v1.4

## 0.4.9.14 - October 8, 2026

- Update to [`tor` 0.4.9.14](https://forum.torproject.org/t/security-release-0-4-9-14/22241)
- Update to gradle 9.8.1
- Fully use gradle toolchain resolver, removing old `COMPILE_OPTIONS` blocks from `build.gradle.kts`

## 0.4.9.13.2 - October 5, 2026

- small build update for official public release

## 0.4.9.13.1 - October 2, 2026

- use [`openssl` 3.5.9](https://github.com/openssl/openssl/releases#release-openssl-3.5.9)
- [fix crash on APIs 24 + 25](https://github.com/guardianproject/tor-android/pull/200)
- Update `README.md`, added `CHANGELOG.md`
