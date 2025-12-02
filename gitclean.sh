#!/usr/bin/env bash

RED="\033[31m"
YELLOW="\033[33m"
RESET="\033[0m"

root=$1
depth=$(($2 + 1)) # Maybe remove the + 1 but it is intuitive

if [[ $root == "" ]]; then
    echo "Error no directory found to search in"
    exit 1
fi

if [[ $depth == "" ]]; then
    echo "Specify depth to search after directory argument"
    exit 1
fi


cd "$root" || { echo "Error: cannot cd into $root"; exit 1; }

echo "Searching in: $root with a depth of: $depth"
printf '\n'

CHANGES=()
SKIPPED=()

while read -r gitdir; do
    parent=$(dirname "$gitdir")
    cd "$parent" || {
        SKIPPED+=("$parent | Cannot cd into $parent")
        echo "Error: cannot cd into $parent"
        }

    # Check if repo is a real git repo or just has .git dir
    if  ! ( git rev-parse --is-inside-work-tree >/dev/null 2>&1 ); then
        SKIPPED+=("$parent | Not a valid git repo")
        continue
    fi
    
    # Check for diffs and cached
    if ! (git diff --quiet 2>/dev/null && git diff --quiet --cached 2>/dev/null); then
        CHANGES+=("$parent | Uncommited Changes")
        continue # No more checks required
    fi

    if ! ( git rev-parse --abbrev-ref --symbolic-full-name @{u} >/dev/null 2>&1 ); then
        SKIPPED+=("$parent | No upstream found")
        continue
    fi

    unpushed=$(git rev-list --count @{u}..HEAD 2>/dev/null || echo 0)
    behind=$(git rev-list --count HEAD..@{u} 2>/dev/null || echo 0)
    CHANGES+=("$parent | $behind behind | $unpushed ahead")
done < <(find "$root" -maxdepth $depth -type d -name '.git')


echo -e "${RED}=== REPOS NEEDING ATTENTION ===${RESET}"

for i in "${CHANGES[@]}"; do
    echo "$i"
done

echo -e "\n${YELLOW}=== SKIPPED REPOS ===${RESET}"

for i in "${SKIPPED[@]}"; do
    echo "$i"
done