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

# This script assumes that we are on the most current version of the
# main branch. At the last update of this script that was commit
# dc4bf99322bb9a4c59483d24c2c40d1df2d1b726

check_for_uncommitted_changes

add_branches \
    "Auto DJ" \
    "Calculate remaining play time for the Auto DJ queue" \
    --branch rtm_autodj_deckattributes \
    --branch rtm_autodj_trackattributes \
    --branch rtm_autodj_calculatetransition \
    --branch rtm_autodj_displayremaining \
    --branch rtm_autodj_remaining

# Keyboard controls for editing the star rating in the tracks table
merge_branch rtm_fix-star-rating-editor

# Track Info Dialog fixes & improvements
merge_branch rtm_trackinfo_readonlyfields
merge_branch rtm_trackinfo_leftright_original
# merge_branch rtm_trackinfo_lastplayed
merge_branch rtm_trackinfo_colorpicker
merge_branch rtm_trackinfo_multiline
merge_branch rtm_trackinfo_button
merge_branch rtm_trackinfo_alignment
merge_branch rtm_trackinfo_starrating
merge_branch rtm_trackinfo_updown

# Usability improvements for the loop size & beat jump size controls
merge_branch rtm_beatspinbox

# Toast notifications when tracks are added to / removed from playlists and the Auto DJ queue
merge_branch wip_toast-notifications

# Re-enable search in the Auto DJ view
merge_branch rtm_style-active-search-control
merge_branch rtm_autodj_search

# Highlight the Auto DJ node if the queue contains the currently selected track
merge_branch rtm_autodj_selectedtrack

# Subcrates & necessary foundational improvements to drag & drop
merge_branch rtm_sidebar_dragdrop
merge_branch rtm_sidebar_autocollapse
merge_branch rtm_sidebar_longhover
merge_branch rtm_sidebar_restore
merge_branch rtm_treeitem_url
merge_branch rtm_treeitem_index
# merge_branch rtm_treeitem_expandable # Not needed
merge_branch rtm_subcrates
merge_branch rtm_subcrates_nestedmenus
# merge_branch rtm_subcrates_more

# Context menu uncluttering for crates & playlists
merge_branch rtm_crates_moremenu
merge_branch rtm_playlists_moremenu

# "Export all" for crates
merge_branch rtm_crates_enginedj
merge_branch rtm_crates_exportall

# --repair-database and --migrate-database CLI options
merge_branch rtm_cli_repairdatabase
merge_branch rtm_cli_migratedatabase

# "Reset Played State" menu item, and accurate
# "played_at" tracking for set logs
merge_branch rtm_setlog_resetplayed
merge_branch rtm_setlog_storeplayedat

# Currently not used
# merge_branch wip_misc_stuff
# merge_branch rtm_serato_id
# merge_branch rtm_traktor_id
# merge_branch rtm_rekordbox_id
# merge_branch rtm_playlist_id

# merge_branch ready-for-merge/sound-device-reload # Skipped, not necessary yet
# merge_branch wip/more-hotcue-buttons # Skipped, not necessary yet
# merge_branch wip/auto-fade-controller # Skipped, not necessary yet
# merge_branch wip/soft-pitch-ramp # Skipped, not necessary yet
# merge_branch wip/metadata-push # Skipped, not necessary yet
# merge_branch ext/ronso0/trackmenu-left-close-submenu # https://github.com/mixxxdj/mixxx/pull/13602 # Replaced by rtm_subcrates_nestedmenus
merge_branch ext/ronso0/cpu-pinning # https://github.com/mixxxdj/mixxx/pull/12806/
merge_branch ext/ronso0/waveform-zoom-controlpotmeter # https://github.com/mixxxdj/mixxx/pull/12387
# merge_branch ext/makszim/playlist-folder-structure # https://github.com/mixxxdj/mixxx/pull/16669
merge_branch rtm_playlists_folders # Custom version of https://github.com/mixxxdj/mixxx/pull/16669
merge_branch ext/coaux/patch_plexport # https://github.com/mixxxdj/mixxx/pull/16698
