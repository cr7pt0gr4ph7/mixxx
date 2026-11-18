#!/bin/bash
# README: This script creates the contents of the 'staging' branch
#         from the feature branches plus the current main branch.
#
#         This script exists because the feature branches are developed
#         in parallel, but should be integrated into the main branch
#         in a linearized fashion.
#
# RERERE: The script assumes that https://git-scm.com/book/en/v2/Git-Tools-Rerere
#         is enabled to allow for automatic conflict resolution, but should also
#         work if it isn't. To enable it, run:
#
#         git config rerere.enabled true
#
#         Conflict resolutions will be recorded to .git/rr-cache
set -o errexit

MERGE_UTILS_LOCATION="$(dirname $(realpath "$0"))/UTILS_FOR_STAGING_MERGE_SCRIPT.sh"

case $MERGE_SCRIPT__IS_ISOLATED_COPY in
yes)
    echo "[Internal] Running as isolated copy of merge script from $(realpath "$0")"
    export MERGE_SCRIPT__IS_ISOLATED_COPY=
    MERGE_UTILS_LOCATION="$(realpath "$0")_utils"
    ;;
*)
    # Copy the script to a temporary location and run it again
    export MERGE_SCRIPT__IS_ISOLATED_COPY="yes"
    MERGE_SCRIPT__ISOLATED_COPY_LOCATION=/tmp/staging_merge_script_$RANDOM
    MERGE_SCRIPT__ORIGINAL_LOCATION="$(realpath "$0")"
    echo "[Internal] Copying merge script from ${MERGE_SCRIPT__ORIGINAL_LOCATION} to temporary location at ${MERGE_SCRIPT__ISOLATED_COPY_LOCATION}"
    cp "$MERGE_SCRIPT__ORIGINAL_LOCATION" "$MERGE_SCRIPT__ISOLATED_COPY_LOCATION"

    MERGE_UTILS__ISOLATED_COPY_LOCATION="${MERGE_SCRIPT__ISOLATED_COPY_LOCATION}_utils"
    MERGE_UTILS__ORIGINAL_LOCATION="${MERGE_UTILS_LOCATION}"
    echo "[Internal] Copying merge utils from ${MERGE_UTILS__ORIGINAL_LOCATION} to temporary location at ${MERGE_UTILS__ISOLATED_COPY_LOCATION}"
    cp "$MERGE_UTILS__ORIGINAL_LOCATION" "$MERGE_UTILS__ISOLATED_COPY_LOCATION"

    # Run from temporary location
    echo "[Internal] Running temporary copy of merge script"
    "$MERGE_SCRIPT__ISOLATED_COPY_LOCATION" "$@"
    # echo "FATAL: Failed to execute temporary copy of merge script"
    exit 0
    ;;
esac

# Import utility functions
source "${MERGE_UTILS_LOCATION}"

parse_args "$@"

# This script assumes that we are on the most current version of the
# main branch. At the last update of this script that was commit
# dc4bf99322bb9a4c59483d24c2c40d1df2d1b726

check_for_uncommitted_changes

add_branches "Auto DJ" \
    "Calculate remaining play time for the Auto DJ queue" \
    --branch rtm_autodj_deckattributes \
    --branch rtm_autodj_trackattributes \
    --branch rtm_autodj_calculatetransition \
    --branch rtm_autodj_displayremaining \
    --branch rtm_autodj_remaining

add_branches "Tracks Table" \
    "Keyboard controls for editing the star rating in the tracks table" \
    --branch rtm_fix-star-rating-editor

add_branches "Track Info Dialog" \
    "Track Info Dialog fixes & improvements" \
    --branch rtm_trackinfo_readonlyfields \
    --branch rtm_trackinfo_leftright \
    --branch rtm_trackinfo_lastplayed --skip \
    --branch rtm_trackinfo_colorpicker \
    --branch rtm_trackinfo_multiline \
    --branch rtm_trackinfo_button \
    --branch rtm_trackinfo_alignment \
    --branch rtm_trackinfo_starrating \
    --branch rtm_trackinfo_updown

add_branches "Beat & Loop Size" \
    "Usability improvements for the loop size & beat jump size controls" \
    --branch rtm_beatspinbox

add_branches "Toast Notifications" \
    "Toast notifications when tracks are added to / removed from playlists and the Auto DJ queue" \
    --branch wip_toast-notifications --is-wip

add_branches "Auto DJ" \
    "Re-enable search in the Auto DJ view" \
    --branch rtm_style-active-search-control \
    --branch rtm_autodj_search

add_branches "Auto DJ" \
    "Highlight the Auto DJ node if the queue contains the currently selected track" \
    --branch rtm_autodj_selectedtrack

add_branches "Nested Crates & Playlists" \
    "Necessary foundational improvements to drag & drop" \
    --branch rtm_sidebar_dragdrop \
    --branch rtm_sidebar_autocollapse \
    --branch rtm_sidebar_longhover --is-optional \
    --branch rtm_sidebar_restore \
    --branch rtm_treeitem_url \
    --branch rtm_treeitem_index \
    --branch rtm_treeitem_expandable --skip --not-needed

add_branches "Nested Crates & Playlists" \
    "Subcrates" \
    --branch rtm_subcrates \
    --branch rtm_subcrates_nestedmenus \
    --branch rtm_subcrates_more --skip --is-stale

add_branches "Tracks Table" \
    "Context menu uncluttering for crates & playlists" \
    --branch rtm_crates_moremenu \
    --branch rtm_playlists_moremenu

add_branches "Crates" \
    "\"Export all\" for crates" \
    --branch rtm_crates_enginedj \
    --branch rtm_crates_exportall

add_branches "CLI" \
    "--repair-database CLI option & menu item for forcing a database repair" \
    --branch rtm_cli_repairdatabase

add_branches "CLI" \
    "--migrate-database CLI option for forcing a database migration" \
    --branch rtm_cli_migratedatabase

add_branches "Setlogs" \
    "\"Reset Played State\" menu item for setlogs" \
    --branch rtm_setlog_resetplayed

add_branches "Unused" \
    "Currently not used" \
    --branch wip_misc_stuff --skip --is-unused --is-stale \
    --branch rtm_serato_id --skip --is-unused --is-stale \
    --branch rtm_traktor_id --skip --is-unused --is-stale \
    --branch rtm_rekordbox_id --skip --is-unused --is-stale \
    --branch rtm_playlist_id --skip --is-unused --is-stale

add_branches "Unused" \
    "Skipped, not necessary yet" \
    --branch ready-for-merge/sound-device-reload --skip -m "Skipped, not necessary yet" \
    --branch wip/more-hotcue-buttons --skip -m "Skipped, not necessary yet" \
    --branch wip/auto-fade-controller --skip -m "Skipped, not necessary yet" \
    --branch wip/soft-pitch-ramp --skip -m "Skipped, not necessary yet" \
    --branch wip/metadata-push --skip -m "Skipped, not necessary yet"

add_branches "Pull Requests" \
    "PRs by other authors" \
    --branch ext/ronso0/trackmenu-left-close-submenu \
        --skip -m "Replaced by rtm_subcrates_nestedmenus" \
        --stale --external --pr https://github.com/mixxxdj/mixxx/pull/13602 \
    --branch ext/ronso0/cpu-pinning \
        --external --pr https://github.com/mixxxdj/mixxx/pull/12806/ \
    --branch ext/ronso0/waveform-zoom-controlpotmeter \
        --external --pr https://github.com/mixxxdj/mixxx/pull/12387 \
    --branch ext/makszim/playlist-folder-structure \
        --skip -m "Replaced by rtm_playlist_folders" \
        --stale --external --pr https://github.com/mixxxdj/mixxx/pull/16669 \
    --branch ext/coaux/patch_plexport \
        --external --pr https://github.com/mixxxdj/mixxx/pull/16698

add_branches "Nested Crates & Playlists" \
    "Sub-Playlists" \
    --branch rtm_playlists_folders \
        --message "Custom version of https://github.com/mixxxdj/mixxx/pull/16669"
