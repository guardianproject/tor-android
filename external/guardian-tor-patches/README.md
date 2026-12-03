# About `external/guardian-tor-patches`

Historically The Guardian Project maintianed a seperate fork of `tor` and with every `tor` release they'd apply additional commits on top of it to package `tor` up for Orbot and Android more generally.

- The original fork of tor was at https://github.com/guardianproject/tor
- More recent releases of `tor-android` were using the fork at https://github.com/bitmold/tor

By the time of `tor` 0.4.9.17, the Guardian Project applied 20 additional commits, these were written by GP members and external contributors. 

14 of them were here, we no longer include: 

- `0009-gitlab-ci-add-cppcheck-job.patch` and `0010-gitlab-ci-add-complete-Android-build-and-test-run-in.patch`. They were both removed in `tor-android` commit `a90079efd4b3b4b48d9b037a0d4fccb101573133`. These caused merge conflcits with tor's own .gitlab-ci.yml, and pertian to a gitlab fork of `tor` of the Guardian Project.
- `0011-do-not-use-SHARE_DATADIR-on-Android.patch` and `0012-On-Android-get_data_directory-should-not-use-LOCALST.patch`. These were both removed in `tor-android` commit `a90079efd4b3b4b48d9b037a0d4fccb101573133`. Both of these patches are no-ops becuase they have been upstreamed into `tor`. Applying them does nothing so they are removed from here.
- `0015-add-Guardian-Project-FUNDING.yml.patch` - adds a sponsorship configuration for GP's old GitLab fork ot tor
- `0016-disable-gitlab-ci-for-now-so-it-doesn-t-use-2000-min.patch` Disables the CI on GP's old GitLab fork of tor


After adding patch `0021-Github-204-use-after-free-in-prepareFileDescriptor-e.patch`, the patch files were renumbered to reflect the missing patches.
