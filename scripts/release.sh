#!/bin/bash
# Run from a clean main branch with GitHub CLI authentication.
set -euo pipefail
cd "$(dirname "$0")/.."
export GH_HOST=github.com
repo=Jacobmedford/Redglass
[[ "$(gh api user --jq .login)" == Jacobmedford ]]
[[ "$(git branch --show-current)" == main && -z "$(git status --porcelain)" ]]
version=$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' Info.plist)
tag="v$version"
file="Redglass-$version-$(uname -m).dmg"
if [[ ! -f dist/$file ]]; then scripts/build.sh --dmg; fi
(cd dist && shasum -a 256 -c "$file.sha256")
public_repo() {
    [[ "$(gh repo view "$repo" --json visibility --jq .visibility)" == PUBLIC ]] || exit 1
}
public_repo
git -c credential.helper= -c 'credential.helper=!gh auth git-credential' push "https://github.com/$repo.git" HEAD:refs/heads/main
public_repo
gh release create "$tag" "dist/$file" "dist/$file.sha256" --repo "$repo" --target "$(git rev-parse HEAD)" --prerelease --title "Redglass $version" --notes "macOS 13+. Ad hoc signed, not notarized. Filters start off. Right-click the crescent to restore."
