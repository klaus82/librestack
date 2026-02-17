#!/bin/bash
#
# Sync changes from main branch to minimal-s3 branch
#
# This script synchronizes file changes from the main branch to the minimal-s3
# branch, ensuring the minimal branch stays up-to-date with relevant changes.
#

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
MANIFEST_FILE="$SCRIPT_DIR/manifest.json"
SOURCE_BRANCH="${SOURCE_BRANCH:-main}"
TARGET_BRANCH="${TARGET_BRANCH:-minimal-s3}"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

log_debug() {
    if [ "$VERBOSE" = "1" ]; then
        echo -e "${BLUE}[DEBUG]${NC} $1"
    fi
}

usage() {
    cat <<EOF
Usage: $0 [OPTIONS]

Sync changes from source branch to minimal-s3 branch.

Options:
    -s, --source BRANCH     Source branch (default: main)
    -t, --target BRANCH     Target branch (default: minimal-s3)
    -c, --commit COMMIT     Specific commit to cherry-pick
    -r, --range FROM..TO    Range of commits to cherry-pick
    -v, --verbose           Verbose output
    -h, --help              Show this help message

Examples:
    # Sync latest changes from main
    $0

    # Sync specific commit
    $0 --commit abc123

    # Sync range of commits
    $0 --range abc123..def456

    # Sync from different source branch
    $0 --source develop

EOF
    exit 0
}

# Parse arguments
COMMIT=""
COMMIT_RANGE=""
VERBOSE=0

while [[ $# -gt 0 ]]; do
    case $1 in
        -s|--source)
            SOURCE_BRANCH="$2"
            shift 2
            ;;
        -t|--target)
            TARGET_BRANCH="$2"
            shift 2
            ;;
        -c|--commit)
            COMMIT="$2"
            shift 2
            ;;
        -r|--range)
            COMMIT_RANGE="$2"
            shift 2
            ;;
        -v|--verbose)
            VERBOSE=1
            shift
            ;;
        -h|--help)
            usage
            ;;
        *)
            log_error "Unknown option: $1"
            usage
            ;;
    esac
done

# Check prerequisites
if [ ! -f "$MANIFEST_FILE" ]; then
    log_error "Manifest file not found: $MANIFEST_FILE"
    exit 1
fi

if ! command -v jq &> /dev/null; then
    log_error "jq is required but not installed"
    exit 1
fi

cd "$REPO_ROOT"

# Check if we're in a git repository
if [ ! -d .git ]; then
    log_error "Not in a git repository"
    exit 1
fi

# Check if branches exist
if ! git show-ref --verify --quiet "refs/heads/$SOURCE_BRANCH"; then
    log_error "Source branch '$SOURCE_BRANCH' does not exist"
    exit 1
fi

if ! git show-ref --verify --quiet "refs/heads/$TARGET_BRANCH"; then
    log_error "Target branch '$TARGET_BRANCH' does not exist"
    log_info "Create it first with: scripts/minimal-s3/create_branch.sh"
    exit 1
fi

# Save current branch
CURRENT_BRANCH=$(git rev-parse --abbrev-ref HEAD)
log_debug "Current branch: $CURRENT_BRANCH"

# Checkout target branch
log_info "Switching to $TARGET_BRANCH..."
git checkout "$TARGET_BRANCH"

# Extract file list from manifest
MANIFEST_FILES=$(jq -r '.files[]' "$MANIFEST_FILE")

# Determine commits to sync
if [ -n "$COMMIT" ]; then
    # Single commit
    COMMITS="$COMMIT"
    log_info "Syncing commit: $COMMIT"
elif [ -n "$COMMIT_RANGE" ]; then
    # Commit range
    COMMITS=$(git rev-list --reverse "$COMMIT_RANGE")
    COMMIT_COUNT=$(echo "$COMMITS" | wc -l | tr -d ' ')
    log_info "Syncing $COMMIT_COUNT commits from range: $COMMIT_RANGE"
else
    # Find commits in source that modified manifest files and are not in target
    log_info "Finding new commits in $SOURCE_BRANCH that affect minimal-s3 files..."
    
    # Get commits not yet in target branch
    NEW_COMMITS=$(git log "$TARGET_BRANCH".."$SOURCE_BRANCH" --format="%H" --reverse)
    
    if [ -z "$NEW_COMMITS" ]; then
        log_info "No new commits to sync"
        git checkout "$CURRENT_BRANCH"
        exit 0
    fi
    
    # Filter commits that touch manifest files
    RELEVANT_COMMITS=""
    while IFS= read -r commit; do
        # Check if commit touches any manifest files
        CHANGED_FILES=$(git diff-tree --no-commit-id --name-only -r "$commit")
        
        while IFS= read -r file; do
            if echo "$MANIFEST_FILES" | grep -qxF "$file"; then
                RELEVANT_COMMITS="$RELEVANT_COMMITS $commit"
                log_debug "Commit $commit affects manifest file: $file"
                break
            fi
        done <<< "$CHANGED_FILES"
    done <<< "$NEW_COMMITS"
    
    if [ -z "$RELEVANT_COMMITS" ]; then
        log_info "No relevant commits to sync"
        git checkout "$CURRENT_BRANCH"
        exit 0
    fi
    
    COMMITS=$RELEVANT_COMMITS
    COMMIT_COUNT=$(echo "$COMMITS" | wc -w)
    log_info "Found $COMMIT_COUNT commits to sync"
fi

# Cherry-pick commits
SYNCED=0
FAILED=0

for commit in $COMMITS; do
    log_info "Cherry-picking $commit..."
    
    # Get commit message
    COMMIT_MSG=$(git log -1 --format="%s" "$commit")
    log_debug "  $COMMIT_MSG"
    
    if git cherry-pick "$commit" 2>/dev/null; then
        log_info "✓ Successfully cherry-picked $commit"
        ((SYNCED++))
    else
        # Check if it's a conflict or already applied
        if git diff --quiet; then
            # No changes, likely already applied
            log_warn "⊘ Commit $commit appears to be already applied, skipping"
            git cherry-pick --abort 2>/dev/null || true
        else
            # Conflict detected
            log_error "✗ Conflict cherry-picking $commit"
            log_info "Conflict details:"
            git status --short
            
            log_info ""
            log_info "To resolve:"
            log_info "  1. Fix conflicts in the files above"
            log_info "  2. Stage resolved files: git add <files>"
            log_info "  3. Continue: git cherry-pick --continue"
            log_info "  4. Or abort: git cherry-pick --abort && git checkout $CURRENT_BRANCH"
            
            exit 1
        fi
    fi
done

log_info ""
log_info "Sync complete!"
log_info "  Successfully synced: $SYNCED commits"
if [ $FAILED -gt 0 ]; then
    log_warn "  Failed: $FAILED commits"
fi

log_info ""
log_info "Next steps:"
log_info "  1. Review changes: git log --oneline -n $SYNCED"
log_info "  2. Push updates: git push origin $TARGET_BRANCH"
log_info "  3. Return to original branch: git checkout $CURRENT_BRANCH"
