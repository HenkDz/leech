# Vendored from Blood

`abi` and `ui` are packages of [Blood](https://github.com/anomalyco/blood), under the MIT License. [LICENSE](LICENSE) and [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md) come from the root of that repository. The folders keep the layout they have there.

- Source: `pkg/abi` and `pkg/ui` at `0d07ddcf89721ce27cff19f8a346029fc0f28937`, the Blood 0.0.22 release commit.
- Left out: the packages below `pkg/ui` that Leech does not use (`android`, `app`, `desktop`, `examples`, `inbox`, `terminal`, `web`) and Blood's own tests (`*_tests.blood`).
- The commit that adds the folders holds every file unmodified. Every later change is listed below.

To move to a newer Blood, replace the folders with that revision's, then apply the later commits that touch `pkg/ui`.

## Changes

- `package.blood` files: the batches for the tests that were left out are gone, and so is `ui`'s test dependency on `verify`.
