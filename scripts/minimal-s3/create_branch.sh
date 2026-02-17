#!/bin/bash
#
# Create and populate the minimal-s3 branch
#
# This script creates a new minimal-s3 branch containing only the files
# necessary for building the S3-only Docker image.
#

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
MANIFEST_FILE="$SCRIPT_DIR/manifest.json"
BRANCH_NAME="${MINIMAL_BRANCH:-minimal-s3}"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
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

# Check prerequisites
if [ ! -f "$MANIFEST_FILE" ]; then
    log_error "Manifest file not found: $MANIFEST_FILE"
    log_info "Run: python3 scripts/minimal-s3/identify_files.py --output scripts/minimal-s3/manifest.json"
    exit 1
fi

if ! command -v jq &> /dev/null; then
    log_error "jq is required but not installed"
    log_info "Install with: brew install jq (macOS) or apt-get install jq (Linux)"
    exit 1
fi

cd "$REPO_ROOT"

# Check if we're in a git repository
if [ ! -d .git ]; then
    log_error "Not in a git repository"
    exit 1
fi

# Check for uncommitted changes
if ! git diff-index --quiet HEAD --; then
    log_warn "You have uncommitted changes. Please commit or stash them first."
    exit 1
fi

# Get current branch
CURRENT_BRANCH=$(git rev-parse --abbrev-ref HEAD)
log_info "Current branch: $CURRENT_BRANCH"

# Check if minimal-s3 branch already exists
if git show-ref --verify --quiet "refs/heads/$BRANCH_NAME"; then
    log_error "Branch '$BRANCH_NAME' already exists"
    log_info "Delete it first with: git branch -D $BRANCH_NAME"
    exit 1
fi

# Create new orphan branch
log_info "Creating new orphan branch: $BRANCH_NAME"
git checkout --orphan "$BRANCH_NAME"

# Remove all files from staging
log_info "Clearing staging area..."
git rm -rf --cached . > /dev/null 2>&1 || true

# Extract file list from manifest
log_info "Extracting file list from manifest..."
FILES=$(jq -r '.files[]' "$MANIFEST_FILE")
FILE_COUNT=$(echo "$FILES" | wc -l | tr -d ' ')

log_info "Processing $FILE_COUNT files..."

# Copy files from main branch
COPIED=0
SKIPPED=0

while IFS= read -r file; do
    # Check if file exists in main branch
    if git cat-file -e "refs/heads/$CURRENT_BRANCH:$file" 2>/dev/null; then
        # Create directory if needed
        mkdir -p "$(dirname "$file")"
        
        # Extract file from main branch
        git show "refs/heads/$CURRENT_BRANCH:$file" > "$file"
        
        # Add to staging
        git add "$file"
        
        ((COPIED++))
        
        # Progress indicator
        if [ $((COPIED % 100)) -eq 0 ]; then
            log_info "Processed $COPIED/$FILE_COUNT files..."
        fi
    else
        log_warn "File not found in $CURRENT_BRANCH: $file"
        ((SKIPPED++))
    fi
done <<< "$FILES"

log_info "Copied: $COPIED files"
if [ $SKIPPED -gt 0 ]; then
    log_warn "Skipped: $SKIPPED files (not found in $CURRENT_BRANCH)"
fi

# Create initial commit
log_info "Creating initial commit..."
git commit -m "Initial minimal-s3 branch

This branch contains only the files necessary for building the S3-only
Docker image, reducing repository size for S3-focused users.

Generated from: $CURRENT_BRANCH
Files included: $COPIED
Manifest: scripts/minimal-s3/manifest.json"

log_info "✓ Branch '$BRANCH_NAME' created successfully"
log_info ""
log_info "Next steps:"
log_info "  1. Review the branch: git log --oneline"
log_info "  2. Test the build: docker build -f Dockerfile.s3 -t librestack-s3-minimal ."
log_info "  3. Push to remote: git push -u origin $BRANCH_NAME"
log_info "  4. Switch back to $CURRENT_BRANCH: git checkout $CURRENT_BRANCH"
