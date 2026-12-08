# Releasing Proton Mainstream

Releases are built on a local machine and published as GitHub releases tagged `proton-mainstream-<ver>`, where `<ver>` is the GE-Proton base (`11.14`) and a rebuild of the same base adds a respin number (`11.14.1`). Mainstream OS repackages each release as the `proton-mainstream` pacman package in its [packages repository](https://github.com/MainstreamOS/packages), so a system update brings it to every machine.

1. Commit and push the change to `mainstream`, then run the [manual out-of-tree build](BUILDING.md#manual-out-of-tree-steamrt4-slr-build) through `make redist`.

2. Check the build and write the release assets without publishing anything:

```bash
packaging/release/publish-release.sh ../build
```

This checks that the build is of the checked-out commit, that the tree requires Steam Linux Runtime 4 and has a `proton` script, and writes `proton-mainstream-<ver>.tar.gz` and `proton-mainstream-<ver>.sha512sum` to `../build/release/`. It lists anything that would stop a release and the steps publishing would run. Add `--respin N` for a rebuild of a base that already has a release.

3. Publish:

```bash
packaging/release/publish-release.sh --publish ../build
```

This refuses a source tree with changes outside the directories `protonprep-valve-staging.sh` patches, or a commit that is not on `origin`. It tags the built commit, pushes the tag, creates the GitHub release with both assets, then updates the recipe in a local checkout of [MainstreamOS/packages](https://github.com/MainstreamOS/packages) (set its location with `--packages-repo`) and commits it there. Pushing that commit starts the signed package build:

```bash
git -C <path-to-packages-checkout> push
```
