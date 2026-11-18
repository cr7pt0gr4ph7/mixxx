#!/bin/bash
# README: This script is used by STAGING_MERGE_SCRIPT.sh and contains
#         the actual implementation of the merging logic.

function check_for_uncommitted_changes() {
    if [ -n "$(git status --porcelain)" ]; then
        # There are uncommitted changes. Let the user confirm that this is intentional
        # In practice, the only file that should have uncommitted changes is this merge script.
        # Everything else should be clean.
        echo ""
        git status
        echo ""

        while true; do
            read -r -p "[Warning] Your working directory contains changes. Do you still want to proceed? (y/n) " yn

            case $yn in
                [yY])
                    echo "Proceeding..."
                    break;;
                [nN])
                    echo "Aborting...";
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
    local flag_skip=0
    local flag_wip=0
    local arg_branch_name=

    function add_branches__foreach() {
        if [ -z "$arg_branch_name" ]; then
            if [ $flag_branch -eq 1 ]; then
                echo "[Error] Missing branch name after \"--branch\""
                exit 1
            fi
        elif [ $flag_branch -eq 0 ]; then
            echo "[Error] Missing \"--branch\" before branch name \"$arg_branch_name\""
            exit 1
        elif [ $flag_skip -eq 1 ]; then
            echo "[Skipped] $arg_branch_name was flagged with --skip"
        elif [ $flag_wip -eq 1 ]; then
            echo "[Branch] $arg_branch_name (WIP)"
            merge_branch $arg_branch_name
        else
            echo "[Branch] $arg_branch_name"
            merge_branch $arg_branch_name
        fi
    }

    while true; do
        shift || break
        case $1 in
        --branch)
            add_branches__foreach
            arg_branch_name=
            flag_branch=1
            flag_skip=0
            flag_wip=0
            ;;
        --skip)
            flag_skip=1
            ;;
        --wip)
            flag_wip=1
            ;;
        --*)
            echo "[Error] Unknown flag: $1"
            exit 1
            ;;
        *)
            arg_branch_name="$1"
            ;;
        esac
    done

    if [ -n "$arg_branch_name" ]; then
        add_branches__foreach
    fi
    arg_branch_name=
    flag_branch=0
    flag_skip=0
    flag_wip=0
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
        echo "[Skipped] $source_branch has already been merged into the target branch"
    else
        echo "[Merging] $source_branch (type: $branch_type) is being merged"
        local commit_message="Merge remote-tracking branch '$source_branch' into '$target_branch'"

        git merge --rerere-autoupdate -m "${message_prefix}$commit_message" "$source_branch" && git_merge_exitcode=$? || git_merge_exitcode=$?
        if [ "$git_merge_exitcode" -ne 0 ]; then
            # There was a conflict, but rerere might have already resolved it.
            # Check if the working directory is clean to see if that is the case.
            git diff --quiet && git_diff_exitcode=$? || git_diff_exitcode=$?
            if [ "$git_diff_exitcode" -eq 0 ]; then
                echo "It seems like all conflicts could be automatically resolved. Committing the result and continuing."
                git commit -m "${conflict_message_prefix}$commit_message"
            else
                echo "[Warning] Merge failed. Please resolve all merge conflicts, commit the result and rerun this script."
                exit 1
            fi
        fi
    fi
}
