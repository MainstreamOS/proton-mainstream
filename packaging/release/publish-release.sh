#!/usr/bin/env bash
# publish-release.sh: turn an out-of-tree `make redist` build into a
# proton-mainstream GitHub release and point the [mainstream] package at it.
#
# Usage: publish-release.sh [--respin N] [--staging DIR] [--packages-repo DIR] [--publish] BUILD_DIR
#
# Without --publish it checks the build, writes the two release assets to the
# staging folder and prints what publishing would do. Nothing leaves the machine.

set -euo pipefail

: "${GH_REPO:=MainstreamOS/proton-mainstream}"
: "${MAX_ASSET_BYTES:=2147483647}"
# protonprep-valve-staging.sh patches these tracked directories in place; any
# other tracked change means the build is not the commit it claims to be.
PREP_DIRS=(lsteamclient steam_helper umu_helper vrclient_x64 wineopenxr)

die() { echo "publish-release: $*" >&2; exit 1; }
usage() { sed -n '4,8s/^# \{0,1\}//p' "$0"; exit "${1:-0}"; }

respin=""; staging=""; pkgrepo="$HOME/Documents/GitHub/packages"; publish=false; build=""
while [ $# -gt 0 ]; do
    case "$1" in
        --respin) respin="${2:-}"; shift 2 ;;
        --respin=*) respin="${1#*=}"; shift ;;
        --staging) staging="${2:-}"; shift 2 ;;
        --staging=*) staging="${1#*=}"; shift ;;
        --packages-repo) pkgrepo="${2:-}"; shift 2 ;;
        --packages-repo=*) pkgrepo="${1#*=}"; shift ;;
        --publish) publish=true; shift ;;
        -h|--help) usage 0 ;;
        -*) echo "unknown option: $1" >&2; usage 2 ;;
        *) [ -z "$build" ] || usage 2; build="$1"; shift ;;
    esac
done
[ -n "$build" ] || usage 2
[ -z "$respin" ] || [[ "$respin" =~ ^[1-9][0-9]*$ ]] || die "--respin takes a number from 1 up"
build="$(realpath -e "$build")" || die "no build directory $build"
[ -n "$staging" ] || staging="$build/release"

mkvar() { sed -nE "s/^$1[[:space:]]*:=[[:space:]]*(.*[^[:space:]])[[:space:]]*$/\1/p" "$build/Makefile" | tail -n1; }
[ -f "$build/Makefile" ] || die "$build has no Makefile from configure.sh"
src="$(mkvar SRCDIR)"; build_name="$(mkvar BUILD_NAME)"
[ -n "$src" ] && [ -n "$build_name" ] || die "could not read SRCDIR and BUILD_NAME from $build/Makefile"
tree="$build/$build_name"
[ -d "$tree" ] || die "no redist tree at $tree (run 'make redist' first)"
g() { git -C "$src" "$@"; }

# The tree records `git describe --tags` of the source at build time.
read -r _ described _ 2>/dev/null < "$tree/version" || die "the build has no version file"
commit="$(g rev-parse -q --verify "$described^{commit}")" || die "the build's version '$described' is not a commit in $src"
head="$(g rev-parse HEAD)"
[ "$commit" = "$head" ] || die "the build is of ${commit:0:12} but $src is at ${head:0:12}; rebuild or check out the built commit"

base_file="$(g show "$commit:VERSION" | tr -d '[:space:]')"
base_desc="$(g describe --tags --abbrev=0 --match 'GE-Proton*' "$commit")" || die "no GE-Proton tag below ${commit:0:12}"
[ "$base_file" = "$base_desc" ] || die "VERSION says $base_file but the nearest GE tag is $base_desc"
[[ "$base_file" =~ ^GE-Proton([0-9]+)-([0-9]+)$ ]] || die "unexpected VERSION '$base_file'"
ver="${BASH_REMATCH[1]}.${BASH_REMATCH[2]}${respin:+.$respin}"
tag="proton-mainstream-$ver"
top="proton-mainstream-$ver"
tarball="$top.tar.gz"
sumfile="$top.sha512sum"

[ -f "$tree/proton" ] && [ -x "$tree/proton" ] || die "the build has no executable proton script"
grep -Eq '"require_tool_appid"[[:space:]]+"4183110"' "$tree/toolmanifest.vdf" 2>/dev/null \
    || die "the build's toolmanifest.vdf does not require Steam Linux Runtime 4 (4183110)"

blockers=()
dirty="$(g status --porcelain=v1 --untracked-files=no --ignore-submodules=dirty | while IFS= read -r line; do
    path="${line:3}"; ok=false
    for d in "${PREP_DIRS[@]}"; do case "$path" in "$d"/*) ok=true ;; esac; done
    $ok || printf '%s\n' "$line"
done)"
[ -z "$dirty" ] || blockers+=("$src has changes outside the protonprep directories:"$'\n'"$dirty")
$publish && { g fetch --quiet origin || die "could not fetch origin"; }
remote_branches="$(g branch -r --contains "$commit")"
grep -q '^[[:space:]]*origin/' <<<"$remote_branches" \
    || blockers+=("${commit:0:12} is not on any origin branch (push it first)")
if g rev-parse -q --verify "refs/tags/$tag" >/dev/null; then
    blockers+=("tag $tag already exists locally (use --respin for a rebuild of the same base)")
fi

if $publish; then
    [ ${#blockers[@]} -eq 0 ] || { printf 'publish-release: %s\n' "${blockers[@]}" >&2; exit 1; }
    if g ls-remote --exit-code --tags origin "refs/tags/$tag" >/dev/null 2>&1; then
        die "tag $tag already exists on origin"
    fi
    gh auth status >/dev/null 2>&1 || die "gh is not signed in"
    releases="$(gh release list -R "$GH_REPO" --limit 500 --json tagName -q '.[].tagName')" \
        || die "could not list the releases of $GH_REPO"
    if grep -qx "$tag" <<<"$releases"; then
        die "$GH_REPO already has a release $tag"
    fi
    [ -x "$pkgrepo/scripts/update-proton-recipe.sh" ] || die "no update-proton-recipe.sh in $pkgrepo"
    git -C "$pkgrepo" diff --cached --quiet || die "$pkgrepo has staged changes; commit or unstage them first"
    git -C "$pkgrepo" diff --quiet -- pkgbuilds/proton-mainstream/PKGBUILD packages.list \
        || die "$pkgrepo has uncommitted edits to the recipe or packages.list"
fi

echo "build:   $tree"
echo "source:  $src at ${commit:0:12} ($described)"
echo "version: $ver   tag: $tag"

mkdir -p "$staging"
rm -rf "${staging:?}/$top" "$staging/$tarball" "$staging/$sumfile"
# Hard links keep the copy free; the vdf is replaced, never edited in place.
cp -al "$tree" "$staging/$top" 2>/dev/null || cp -a "$tree" "$staging/$top"
rm -f "$staging/$top/compatibilitytool.vdf"
cat > "$staging/$top/compatibilitytool.vdf" <<VDF
"compatibilitytools"
{
  "compat_tools"
  {
    "proton-mainstream"
    {
      "install_path" "."
      "display_name" "Proton Mainstream $ver"
      "from_oslist"  "windows"
      "to_oslist"    "linux"
    }
  }
}
VDF
gz=(gzip); command -v pigz >/dev/null && gz=(pigz)
echo "packing $tarball ..."
tar -C "$staging" --sort=name --owner=0 --group=0 --numeric-owner -cf - "$top" | "${gz[@]}" > "$staging/$tarball"
rm -rf "${staging:?}/$top"
(cd "$staging" && sha512sum "$tarball" > "$sumfile")

for f in "$tarball" "$sumfile"; do
    size="$(stat -c %s "$staging/$f")"
    [ "$size" -le "$MAX_ASSET_BYTES" ] || die "$f is $size bytes; GitHub refuses release assets over 2 GiB"
done
echo "assets:  $staging/$tarball ($(du -h "$staging/$tarball" | cut -f1))"
echo "         $staging/$sumfile"

notes="Proton Mainstream $ver: $base_file with the Mainstream changes, built from ${commit:0:12} for Steam Linux Runtime 4."
steps=(
    "git -C $src tag -a $tag -m 'Proton Mainstream $ver' ${commit:0:12}"
    "git -C $src push origin refs/tags/$tag"
    "gh release create $tag -R $GH_REPO --verify-tag --title 'Proton Mainstream $ver' $staging/$tarball $staging/$sumfile"
    "$pkgrepo/scripts/update-proton-recipe.sh $tag"
    "git -C $pkgrepo commit -m 'proton-mainstream: build $ver' -- pkgbuilds/proton-mainstream/PKGBUILD packages.list"
)

if ! $publish; then
    if [ ${#blockers[@]} -gt 0 ]; then
        echo
        echo "--publish would refuse this build:"
        printf '  %s\n' "${blockers[@]}"
    fi
    echo
    echo "--publish would run:"
    printf '  %s\n' "${steps[@]}"
    exit 0
fi

done_steps=0
trap 'echo "publish-release: stopped after $done_steps of ${#steps[@]} steps; the remaining ones are:" >&2; printf "  %s\n" "${steps[@]:$done_steps}" >&2' ERR
g tag -a "$tag" -m "Proton Mainstream $ver" "$commit"; done_steps=1
g push origin "refs/tags/$tag"; done_steps=2
gh release create "$tag" -R "$GH_REPO" --verify-tag --title "Proton Mainstream $ver" --notes "$notes" \
    "$staging/$tarball" "$staging/$sumfile"; done_steps=3
(cd "$pkgrepo" && scripts/update-proton-recipe.sh "$tag"); done_steps=4
git -C "$pkgrepo" commit -q -m "proton-mainstream: build $ver" -- pkgbuilds/proton-mainstream/PKGBUILD packages.list; done_steps=5
trap - ERR

echo
echo "Released $tag. Push the recipe bump to start the signed package build:"
echo "  git -C $pkgrepo push"
