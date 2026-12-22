#!/bin/sh
# The home folder layout: where code and data live.
#
#   ~/code/indoorhill/<repo>     my own repos
#   ~/code/<org>/<repo>          an organization's repos; create by hand
#   ~/code/oss/<owner>/<repo>    everyone else's clones
#   ~/code/scratch/<name>        experiments; the IDEs' new-project default
#   ~/data/datasets/<name>/      datasets, each with a SOURCE.md (origin, licence, date)
#   ~/data/models/<name>/        model weights
#   ~/data/runs/<project>/       eval and training outputs
#
# .zshrc's cdpath makes `cd <repo>` work from anywhere for every ~/code/<dir>.
# shellcheck source=scripts/lib.sh
. "$(dirname "$0")/lib.sh"

for dir in code/indoorhill code/oss code/scratch \
    data/datasets data/models data/runs; do
    if [ ! -d "$HOME/$dir" ]; then
        mkdir -p "$HOME/$dir"
        changed "$HOME/$dir"
    fi
done

# ~/data is large and mostly re-downloadable: keep it out of Time Machine.
# The exclusion is an attribute on the folder, so it survives moving the disk.
data_unbacked() {
    case "$1" in
        check) tmutil isexcluded "$HOME/data" | grep -q '^\[Excluded\]' ;;
        apply) tmutil addexclusion "$HOME/data" ;;
    esac
}
ensure "Time Machine excludes ~/data" data_unbacked
