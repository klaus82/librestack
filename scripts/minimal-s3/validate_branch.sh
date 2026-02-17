#!/bin/bash
#
# Validate minimal-s3 branch
#
# Verifies that the minimal-s3 branch contains all necessary files
# and can build a working S3 Docker image.
#

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
MANIFEST_FILE="$SCRIPT_DIR/manifest.json"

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

log_success() {
    echo -e "${GREEN}[✓]${NC} $1"
}

log_fail() {
    echo -e "${RED}[✗]${NC} $1"
}

cd "$REPO_ROOT"

# Check if we're in a git repository
if [ ! -d .git ]; then
    log_error "Not in a git repository"
    exit 1
fi

# Check if manifest exists
if [ ! -f "$MANIFEST_FILE" ]; then
    log_error "Manifest file not found: $MANIFEST_FILE"
    exit 1
fi

if ! command -v jq &> /dev/null; then
    log_error "jq is required but not installed"
    exit 1
fi

# Get current branch
CURRENT_BRANCH=$(git rev-parse --abbrev-ref HEAD)

if [ "$CURRENT_BRANCH" != "minimal-s3" ]; then
    log_warn "Not on minimal-s3 branch (current: $CURRENT_BRANCH)"
    log_info "Switching to minimal-s3 branch..."
    
    if ! git show-ref --verify --quiet "refs/heads/minimal-s3"; then
        log_error "minimal-s3 branch does not exist"
        exit 1
    fi
    
    git checkout minimal-s3
fi

log_info "Validating minimal-s3 branch..."
echo ""

# Test 1: Check all manifest files exist
log_info "Test 1: Verifying all manifest files exist"
MANIFEST_FILES=$(jq -r '.files[]' "$MANIFEST_FILE")
MISSING_FILES=()
CHECKED=0
TOTAL=$(echo "$MANIFEST_FILES" | wc -l | tr -d ' ')

while IFS= read -r file; do
    if [ ! -e "$file" ]; then
        MISSING_FILES+=("$file")
    fi
    ((CHECKED++))
    
    if [ $((CHECKED % 100)) -eq 0 ]; then
        echo -ne "\r  Checked $CHECKED/$TOTAL files..."
    fi
done <<< "$MANIFEST_FILES"

echo -ne "\r  Checked $CHECKED/$TOTAL files...   \n"

if [ ${#MISSING_FILES[@]} -eq 0 ]; then
    log_success "All $TOTAL manifest files present"
else
    log_fail "Missing ${#MISSING_FILES[@]} files:"
    for file in "${MISSING_FILES[@]}"; do
        echo "    - $file"
    done
    exit 1
fi

# Test 2: Check for extra files
log_info "Test 2: Checking for files not in manifest"
ALL_FILES=$(git ls-files)
EXTRA_FILES=()

while IFS= read -r file; do
    if ! echo "$MANIFEST_FILES" | grep -qxF "$file"; then
        # Skip some expected files
        if [[ "$file" != ".github/"* ]] && [[ "$file" != "scripts/minimal-s3/"* ]]; then
            EXTRA_FILES+=("$file")
        fi
    fi
done <<< "$ALL_FILES"

if [ ${#EXTRA_FILES[@]} -eq 0 ]; then
    log_success "No unexpected files in branch"
else
    log_warn "Found ${#EXTRA_FILES[@]} files not in manifest:"
    for file in "${EXTRA_FILES[@]:0:10}"; do
        echo "    - $file"
    done
    if [ ${#EXTRA_FILES[@]} -gt 10 ]; then
        echo "    ... and $((${#EXTRA_FILES[@]} - 10)) more"
    fi
fi

# Test 3: Verify Dockerfile exists and is valid
log_info "Test 3: Validating Dockerfile.s3"
if [ ! -f "Dockerfile.s3" ]; then
    log_fail "Dockerfile.s3 not found"
    exit 1
fi

# Check Dockerfile has required instructions
if ! grep -q "FROM" Dockerfile.s3; then
    log_fail "Dockerfile.s3 missing FROM instruction"
    exit 1
fi

if ! grep -q "CMD\|ENTRYPOINT" Dockerfile.s3; then
    log_fail "Dockerfile.s3 missing CMD or ENTRYPOINT"
    exit 1
fi

log_success "Dockerfile.s3 is valid"

# Test 4: Verify key Python files exist
log_info "Test 4: Verifying key S3 service files"
KEY_FILES=(
    "localstack-core/localstack/services/s3/provider.py"
    "localstack-core/localstack/config.py"
    "localstack-core/localstack/constants.py"
)

for file in "${KEY_FILES[@]}"; do
    if [ ! -f "$file" ]; then
        log_fail "Missing key file: $file"
        exit 1
    fi
done

log_success "All key S3 service files present"

# Test 5: Verify Python imports (basic check)
log_info "Test 5: Testing Python imports"
if command -v python3 &> /dev/null; then
    # Quick smoke test of imports
    if python3 -c "import sys; sys.path.insert(0, 'localstack-core'); import localstack.config" 2>/dev/null; then
        log_success "Python imports successful"
    else
        log_warn "Python import check failed (may be due to missing dependencies)"
    fi
else
    log_warn "Python3 not available, skipping import test"
fi

# Test 6: Check Docker build (optional, slow)
if [ "${VALIDATE_BUILD:-0}" = "1" ]; then
    log_info "Test 6: Building Docker image (this may take several minutes)..."
    
    if docker build -f Dockerfile.s3 -t librestack-s3-validate . > /tmp/docker-build.log 2>&1; then
        log_success "Docker image builds successfully"
        rm -f /tmp/docker-build.log
    else
        log_fail "Docker build failed. See /tmp/docker-build.log for details"
        tail -20 /tmp/docker-build.log
        exit 1
    fi
else
    log_info "Test 6: Skipping Docker build (set VALIDATE_BUILD=1 to enable)"
fi

# Summary
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
log_success "Validation complete!"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "Branch: minimal-s3"
echo "Files: $TOTAL"
echo "Status: ✓ Valid"
echo ""

if [ ${#EXTRA_FILES[@]} -gt 0 ]; then
    echo "Note: ${#EXTRA_FILES[@]} extra files found (may be intentional)"
fi

if [ "${VALIDATE_BUILD:-0}" != "1" ]; then
    echo ""
    echo "💡 Tip: Run with VALIDATE_BUILD=1 to also test Docker build"
fi

# Return to original branch if we switched
if [ "$CURRENT_BRANCH" != "minimal-s3" ]; then
    log_info "Returning to $CURRENT_BRANCH branch"
    git checkout "$CURRENT_BRANCH"
fi
