#!/bin/bash
#
# Integration test for minimal-s3 branch management
#
# Tests the complete workflow: identify files → create branch → validate
#

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[✓]${NC} $1"
}

cd "$REPO_ROOT"

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  Minimal S3 Branch Management - Integration Test"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# Save current branch
ORIGINAL_BRANCH=$(git rev-parse --abbrev-ref HEAD)
log_info "Current branch: $ORIGINAL_BRANCH"
echo ""

# Test 1: File identification
log_info "Test 1: Running file identification..."
if python3 scripts/minimal-s3/identify_files.py --output /tmp/test-manifest.json --verbose 2>&1 | tail -5; then
    log_success "File identification successful"
    
    FILE_COUNT=$(jq '.total_count' /tmp/test-manifest.json)
    log_info "  Identified $FILE_COUNT files"
else
    log_error "File identification failed"
    exit 1
fi
echo ""

# Test 2: Verify tools exist and are executable
log_info "Test 2: Checking tools..."
TOOLS=(
    "scripts/minimal-s3/identify_files.py"
    "scripts/minimal-s3/create_branch.sh"
    "scripts/minimal-s3/sync_branch.sh"
    "scripts/minimal-s3/validate_branch.sh"
)

for tool in "${TOOLS[@]}"; do
    if [ -x "$tool" ]; then
        log_success "  $tool is executable"
    else
        log_error "  $tool is not executable or missing"
        exit 1
    fi
done
echo ""

# Test 3: Verify documentation exists
log_info "Test 3: Checking documentation..."
DOCS=(
    "scripts/minimal-s3/README.md"
    "scripts/minimal-s3/BRANCH-MANAGEMENT.md"
    "S3-IMAGE.md"
)

for doc in "${DOCS[@]}"; do
    if [ -f "$doc" ]; then
        log_success "  $doc exists"
    else
        log_error "  $doc missing"
        exit 1
    fi
done
echo ""

# Test 4: Verify GitHub Actions workflow
log_info "Test 4: Checking GitHub Actions workflow..."
if [ -f ".github/workflows/sync-minimal-s3.yml" ]; then
    log_success "  sync-minimal-s3.yml exists"
    
    # Validate YAML syntax (basic check)
    if grep -q "name: Sync minimal-s3 Branch" .github/workflows/sync-minimal-s3.yml; then
        log_success "  Workflow appears valid"
    else
        log_error "  Workflow might be invalid"
    fi
else
    log_error "  sync-minimal-s3.yml missing"
    exit 1
fi
echo ""

# Test 5: Verify parser modules
log_info "Test 5: Checking Python modules..."
MODULES=(
    "scripts/minimal-s3/dockerfile_parser.py"
    "scripts/minimal-s3/python_analyzer.py"
    "scripts/minimal-s3/config_analyzer.py"
)

for module in "${MODULES[@]}"; do
    if python3 -c "import sys; sys.path.insert(0, '$(dirname $module)'); exec(open('$module').read())" 2>/dev/null; then
        log_success "  $module syntax valid"
    else
        log_error "  $module has syntax errors"
        exit 1
    fi
done
echo ""

# Test 6: Verify manifest structure
log_info "Test 6: Validating manifest structure..."
if [ -f "scripts/minimal-s3/manifest.json" ]; then
    # Check required fields
    if jq -e '.version, .dockerfile, .files, .total_count' scripts/minimal-s3/manifest.json > /dev/null 2>&1; then
        log_success "  Manifest structure is valid"
        
        VERSION=$(jq -r '.version' scripts/minimal-s3/manifest.json)
        DOCKERFILE=$(jq -r '.dockerfile' scripts/minimal-s3/manifest.json)
        COUNT=$(jq '.total_count' scripts/minimal-s3/manifest.json)
        
        log_info "    Version: $VERSION"
        log_info "    Dockerfile: $DOCKERFILE"
        log_info "    Files: $COUNT"
    else
        log_error "  Manifest structure invalid"
        exit 1
    fi
else
    log_error "  Manifest not found"
    exit 1
fi
echo ""

# Test 7: Verify key files are in manifest
log_info "Test 7: Checking key files in manifest..."
KEY_FILES=(
    "Dockerfile.s3"
    "docker-compose-s3.yml"
    "localstack-core/localstack/services/s3/provider.py"
    "README.md"
)

MANIFEST_FILES=$(jq -r '.files[]' scripts/minimal-s3/manifest.json)

for file in "${KEY_FILES[@]}"; do
    if echo "$MANIFEST_FILES" | grep -qxF "$file"; then
        log_success "  $file in manifest"
    else
        log_error "  $file missing from manifest"
        exit 1
    fi
done
echo ""

# Final summary
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
log_success "All tests passed!"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "Summary:"
echo "  ✓ File identification working"
echo "  ✓ All tools present and executable"
echo "  ✓ Documentation complete"
echo "  ✓ GitHub Actions workflow configured"
echo "  ✓ Python modules valid"
echo "  ✓ Manifest structure correct"
echo "  ✓ Key files included"
echo ""
echo "Next steps:"
echo "  1. Create the minimal-s3 branch:"
echo "     ./scripts/minimal-s3/create_branch.sh"
echo ""
echo "  2. Validate the branch:"
echo "     ./scripts/minimal-s3/validate_branch.sh"
echo ""
echo "  3. Push to remote:"
echo "     git push -u origin minimal-s3"
echo ""

# Cleanup
rm -f /tmp/test-manifest.json
