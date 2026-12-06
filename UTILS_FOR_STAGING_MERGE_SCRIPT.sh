#!/bin/bash
# README: This script is used by STAGING_MERGE_SCRIPT.sh and contains
#         the actual implementation of the merging logic.

function echo_stderr() {
    echo "$1" &>2
}

function parse_args() {
    merge_mode=
    case "$1" in
    merge|merge-normal)
        merge_mode=merge-normal
        echo_stderr "[Info] Merging all branches into the staging branch (mode: $merge_mode)"
        ;;
    merge-squash)
        echo_stderr "[Info] Merging all branches into a squashed linear history (mode: $merge_mode)"
        ;;
    merge-rebase|merge-with-rebase)
        merge_mode=merge-rebase
        echo_stderr "[Info] Merging all branches into a complete linear history (mode: $merge_mode)"
        ;;
    rebase)
        merge_mode=update-rebase
        merge_upstream_ref="$2"
        echo_stderr "[Info] Rebasing each branch onto the given upstream ref $merge_upstream_ref (mode: $merge_mode)"
        ;;
    report)
        merge_mode=report
        echo_stderr "[Info] Creating a report of all branches to be merged."
        ;;
    *)
        echo_stderr "[Error] Invalid merge mode $1"
        exit 1
        ;;
    esac

    echo_stderr "[Info] Merge Mode: $merge_mode"
}

function check_for_uncommitted_changes() {
    if [ -n "$(git status --porcelain)" ]; then
        # There are uncommitted changes. Let the user confirm that this is intentional
        # In practice, the only file that should have uncommitted changes is this merge script.
        # Everything else should be clean.
        echo "" >2
        git status >2
        echo "" >2

        while true; do
            read -r -p "[Warning] Your working directory contains changes. Do you still want to proceed? (y/n) " yn >2

            case $yn in
                [yY])
                    echo "Proceeding..." >2
                    break;;
                [nN])
                    echo "Aborting..." >2
                    exit;;
                *) ;;
            esac
        done
    fi
}

function add_branches() {
    local group_title="$1"
    local group_description="$2"
    shift

    local flag_branch=0
    local flag_message=0
    local flag_skip=0
    local flag_wip=0
    local flag_optional=0
    local flag_norebase=0
    local flag_external=0
    local arg_branch_name=
    local arg_message=0
    local output_group_emitted=0

    function add_branches__foreach() {
        if [ -z "$arg_branch_name" ]; then
            if [ $flag_branch -eq 1 ]; then
                echo_stderr "[Error] Missing branch name after \"--branch\""
                exit 1
            fi
        elif [ $flag_branch -eq 0 ]; then
            echo_stderr "[Error] Missing \"--branch\" before branch name \"$arg_branch_name\""
            exit 1
        elif [ $flag_skip -eq 1 ]; then
            echo_stderr "[Skipped] $arg_branch_name was flagged with --skip"
        else
            if [ $flag_wip -eq 1 ]; then
                echo_stderr "[Branch] $arg_branch_name (WIP)"
            else
                echo_stderr "[Branch] $arg_branch_name"
            fi
            case "$merge_mode" in
            merge-normal)
                merge_branch $arg_branch_name
                ;;
            merge-squash|merge-rebase|update-rebase)
                echo_stderr "[Error] Operation mode $1 is not yet implemented"
                exit 1
                ;;
            report)
                if [ $output_group_emitted -eq 0 ]; then
                    echo ""
                    echo "- $group_title"
                    echo "  - $group_description"
                    output_group_emitted=1
                fi
                echo -n "    - "
                if [ $flag_skip -eq 1 ]; then
                    echo -n "~~"
                fi
                echo -n "\`$arg_branch_name\`"
                if [ $flag_wip -eq 1 ]; then
                    echo -n " (WIP)"
                fi
                if [ $flag_external -eq 1 ]; then
                    echo -n " (EXTERNAL)"
                fi
                if [ -n "$arg_pull_request" ]; then
                    echo -n " ($arg_pull_request)"
                fi
                if [ $flag_skip -eq 1 ]; then
                    echo -n "~~"
                fi
                echo ""
                ;;
            *)
                echo_stderr "[Error] Invalid operation mode $1"
                exit 1
                ;;
            esac
        fi
    }

    while true; do
        shift || break
        case $1 in
        -b|--branch)
            add_branches__foreach
            arg_branch_name=
            arg_message=
            arg_pull_request=
            flag_branch=1
            flag_message=0
            flag_pr=0
            flag_skip=0
            flag_wip=0
            flag_optional=0
            flag_norebase=0
            flag_external=0
            ;;
        -s|--skip|--is-not-needed|--not-needed|--is-stale|--stale|--is-unused|--unused)
            flag_skip=1
            ;;
        -w|--is-wip|--wip)
            flag_wip=1
            ;;
        -o|--is-optional|--optional)
            flag_optional=1
            ;;
        -n|--no-rebase)
            flag_norebase=1
            ;;
        -e|--external|--is-external)
            flag_external=1
            flag_norebase=1
            ;;
        -m|--message)
            flag_message=1
            ;;
        -p|--pr)
            flag_pr=1
            ;;
        -*|--*)
            echo "[Error] Unknown flag: $1"
            exit 1
            ;;
        *)
            if [ $flag_message -eq 1 ]; then
                arg_message="$1"
                flag_message=0
            elif [ $flag_pr -eq 1 ]; then
                arg_pull_request="$1"
                flag_pr=0
            else
                arg_branch_name="$1"
            fi
            ;;
        esac
    done

    if [ -n "$arg_branch_name" ]; then
        add_branches__foreach
    fi
    arg_branch_name=
    arg_message=
    arg_pull_request=
    flag_branch=0
    flag_message=0
    flag_optional=0
    flag_skip=0
    flag_wip=0
    flag_norebase=0
}

function merge_branch() {
    local feature_branch=$1
    local branch_type=$2
    local source_branch=origin/$feature_branch
    local target_branch=staging
    local message_prefix=""
    local conflict_message_prefix=""

    case $branch_type in
    "")
        case $source_branch in
        origin/ready-for-merge/*)
            local branch_type=ready
            local message_prefix="[Preview] "
            local conflict_message_prefix="[Preview/Conflicts] "
            ;;
        origin/wip/*)
            local branch_type=wip
            local message_prefix="[WIP] "
            local conflict_message_prefix="[WIP/Conflicts] "
            ;;
        "")
            local branch_type=unknown
            local message_prefix="[Preview/WIP] "
            local conflict_message_prefix="[Preview/WIP/Conflicts] "
            ;;
        esac
        ;;

    ready-for-merge)
        local message_prefix="[Preview] "
        local conflict_message_prefix="[WIP/Conflicts] "
        ;;
    wip)
        local message_prefix="[WIP] "
        local conflict_message_prefix="[WIP/Conflicts] "
        ;;
    esac

    if git merge-base --is-ancestor "$source_branch" HEAD; then
        echo_stderr "[Skipped] $source_branch has already been merged into the target branch"
    else
        echo_stderr "[Merging] $source_branch (type: $branch_type) is being merged"
        local commit_message="Merge remote-tracking branch '$source_branch' into '$target_branch'"

        git merge --rerere-autoupdate -m "${message_prefix}$commit_message" "$source_branch" && git_merge_exitcode=$? || git_merge_exitcode=$?
        if [ "$git_merge_exitcode" -ne 0 ]; then
            # There was a conflict, but rerere might have already resolved it.
            # Check if the working directory is clean to see if that is the case.
            git diff --quiet && git_diff_exitcode=$? || git_diff_exitcode=$?
            if [ "$git_diff_exitcode" -eq 0 ]; then
                echo_stderr "It seems like all conflicts could be automatically resolved. Committing the result and continuing."
                git commit -m "${conflict_message_prefix}$commit_message"
            else
                echo_stderr "[Warning] Merge failed. Please resolve all merge conflicts, commit the result and rerun this script."
                exit 1
            fi
        fi
    fi
}
