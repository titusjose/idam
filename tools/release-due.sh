# For GitHub's release job: writes tag=vX.Y.Z to $GITHUB_OUTPUT if this push has to make a release, else nothing.
# A pushed tag always does, and must be the version in core/about.blood. A push to main does if the tag of its version
# has no release and the app's code is still the tag's.
set -eu
version="$(sed -n 's/.*VERSION: str = "\([^"]*\)".*/\1/p' core/about.blood)"; tag="v$version"
case "$GITHUB_REF" in
  refs/tags/*) [ "$GITHUB_REF" = "refs/tags/$tag" ] || { echo "::error::${GITHUB_REF#refs/tags/} is not the version in core/about.blood, $version"; exit 1; } ;;
  *) git rev-parse -q --verify "refs/tags/$tag" > /dev/null || { echo "$tag is not tagged yet: no release"; exit 0; }
     git diff --quiet "$tag" HEAD -- core walk tidy win cli tools/build.sh LICENSE || { echo "the app has changed since $tag: no release"; exit 0; } ;;
esac
# the list, so that a failed question is an error and not a "no"
if gh release list --limit 200 --json tagName --jq '.[].tagName' > "${RUNNER_TEMP:-/tmp}/releases.txt"; then :; else echo "::error::cannot list the releases"; exit 1; fi
if grep -qx "$tag" "${RUNNER_TEMP:-/tmp}/releases.txt"; then echo "$tag has its release already"; exit 0; fi
echo "$tag needs a release"; echo "tag=$tag" >> "$GITHUB_OUTPUT"
