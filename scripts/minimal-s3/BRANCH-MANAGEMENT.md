# Minimal S3 Branch Management

This directory contains tools for managing the `minimal-s3` branch - a streamlined version of LibreStack containing only files necessary for the S3 service.

## Overview

The `minimal-s3` branch reduces repository size by 70-80%, making it ideal for users who only need S3 functionality.

**Repository Sizes (approximate):**
- Full repository: ~500 MB
- Minimal S3 branch: ~100-150 MB

## Quick Start

### 1. Create the minimal-s3 Branch

```bash
# Generate the manifest (if not already done)
python3 scripts/minimal-s3/identify_files.py --output scripts/minimal-s3/manifest.json --verbose

# Create the minimal-s3 branch
./scripts/minimal-s3/create_branch.sh

# Push to remote
git push -u origin minimal-s3
```

### 2. Use the minimal-s3 Branch

```bash
# Clone only the minimal branch
git clone --single-branch --branch minimal-s3 https://github.com/YOUR_ORG/librestack.git librestack-s3

cd librestack-s3

# Build S3 image
docker build -f Dockerfile.s3 -t librestack-s3 .

# Run S3 service
docker-compose -f docker-compose-s3.yml up
```

### 3. Keep Branches Synchronized

Synchronization happens automatically via GitHub Actions when main branch is updated.

Manual sync:
```bash
# Sync latest changes from main
./scripts/minimal-s3/sync_branch.sh

# Sync specific commit
./scripts/minimal-s3/sync_branch.sh --commit abc123

# Sync commit range
./scripts/minimal-s3/sync_branch.sh --range abc123..def456
```

## Tools

### identify_files.py

Analyzes dependencies and generates a manifest of required files.

**Features:**
- Parses Dockerfile.s3 for ADD/COPY instructions
- Traces Python imports using AST analysis
- Analyzes configuration files (pyproject.toml, MANIFEST.in)
- Handles circular dependencies

**Usage:**
```bash
# Generate manifest
./scripts/minimal-s3/identify_files.py --output manifest.json --verbose

# Output as simple list
./scripts/minimal-s3/identify_files.py --format list

# Analyze different Dockerfile
./scripts/minimal-s3/identify_files.py --dockerfile Dockerfile.custom
```

### create_branch.sh

Creates a new minimal-s3 orphan branch with only required files.

**Features:**
- Creates orphan branch (no history from main)
- Copies files from manifest
- Creates initial commit
- Validates all files present

**Usage:**
```bash
# Create branch (requires manifest.json)
./scripts/minimal-s3/create_branch.sh

# Use custom branch name
MINIMAL_BRANCH=minimal-s3-dev ./scripts/minimal-s3/create_branch.sh
```

**Prerequisites:**
- manifest.json must exist
- No uncommitted changes in working directory
- jq must be installed

### sync_branch.sh

Synchronizes changes from main branch to minimal-s3 branch.

**Features:**
- Cherry-picks relevant commits
- Filters commits by manifest files
- Handles conflicts gracefully
- Supports commit ranges

**Usage:**
```bash
# Sync all new commits
./scripts/minimal-s3/sync_branch.sh

# Sync specific commit
./scripts/minimal-s3/sync_branch.sh --commit abc123

# Sync from different source
./scripts/minimal-s3/sync_branch.sh --source develop

# Sync commit range
./scripts/minimal-s3/sync_branch.sh --range v1.0.0..v1.1.0

# Verbose output
./scripts/minimal-s3/sync_branch.sh --verbose
```

**Conflict Resolution:**
If conflicts occur during cherry-picking:
```bash
# Fix conflicts manually
vim path/to/conflicted/file

# Stage resolved files
git add path/to/conflicted/file

# Continue cherry-pick
git cherry-pick --continue

# Or abort and start over
git cherry-pick --abort
```

## GitHub Actions Workflow

The `.github/workflows/sync-minimal-s3.yml` workflow automatically syncs changes:

**Triggers:**
- Push to main branch (when manifest files change)
- Manual dispatch with optional commit selection

**Process:**
1. Checkout minimal-s3 branch
2. Cherry-pick new commits from main
3. Push changes to minimal-s3
4. Verify Docker build succeeds

**Manual Trigger:**
```bash
# Via GitHub UI: Actions → Sync minimal-s3 Branch → Run workflow
# Or via GitHub CLI:
gh workflow run sync-minimal-s3.yml
gh workflow run sync-minimal-s3.yml -f commit=abc123
gh workflow run sync-minimal-s3.yml -f source_branch=develop
```

## Manifest File Format

The `manifest.json` file lists all required files:

```json
{
  "version": "1.0",
  "dockerfile": "Dockerfile.s3",
  "files": [
    "README.md",
    "Dockerfile.s3",
    "localstack-core/localstack/services/s3/provider.py",
    ...
  ],
  "total_count": 1339
}
```

## Maintenance

### Updating the Manifest

When dependencies change, regenerate the manifest:

```bash
# Regenerate manifest
python3 scripts/minimal-s3/identify_files.py --output scripts/minimal-s3/manifest.json --verbose

# Commit the updated manifest
git add scripts/minimal-s3/manifest.json
git commit -m "Update minimal-s3 manifest"

# Next sync will use the new manifest
./scripts/minimal-s3/sync_branch.sh
```

### Branch Verification

Verify the minimal-s3 branch can build successfully:

```bash
# Switch to minimal-s3
git checkout minimal-s3

# Build Docker image
docker build -f Dockerfile.s3 -t librestack-s3-test .

# Run tests (if available)
docker run --rm librestack-s3-test python -c "import localstack.services.s3; print('✓ S3 imports work')"
```

### Troubleshooting

**Problem:** Branch creation fails with "Branch already exists"
```bash
# Delete existing branch
git branch -D minimal-s3

# Delete from remote (if pushed)
git push origin --delete minimal-s3

# Recreate
./scripts/minimal-s3/create_branch.sh
```

**Problem:** Sync fails with conflicts
```bash
# Check conflicting files
git status

# Option 1: Resolve manually
vim conflicted-file.py
git add conflicted-file.py
git cherry-pick --continue

# Option 2: Skip commit
git cherry-pick --skip

# Option 3: Abort and investigate
git cherry-pick --abort
git log main..minimal-s3
```

**Problem:** Missing dependencies after sync
```bash
# Regenerate manifest
python3 scripts/minimal-s3/identify_files.py --output scripts/minimal-s3/manifest.json --verbose

# Compare with current branch
git diff main:scripts/minimal-s3/manifest.json scripts/minimal-s3/manifest.json

# Add missing files manually
git checkout main -- path/to/missing/file.py
git add path/to/missing/file.py
git commit -m "Add missing dependency: file.py"
```

## Architecture

```
main branch                    minimal-s3 branch
┌─────────────┐               ┌─────────────┐
│  Full Repo  │               │   Minimal   │
│   ~500 MB   │               │   ~100 MB   │
│             │               │             │
│  - All      │   manifest    │  - S3 files │
│    services │   ───────────>│    only     │
│  - Tests    │   identify_   │  - Docker   │
│  - Docs     │   files.py    │    files    │
│  - Tools    │               │  - Core     │
│             │               │    deps     │
└─────────────┘               └─────────────┘
      │                              ▲
      │                              │
      └──────────────────────────────┘
           sync_branch.sh
         (cherry-pick changes)
```

## Best Practices

1. **Always verify builds after sync**
   ```bash
   docker build -f Dockerfile.s3 -t test .
   ```

2. **Commit manifest updates separately**
   - Don't mix manifest updates with code changes
   - Makes sync history cleaner

3. **Use descriptive commit messages**
   - Helps identify relevant commits during sync
   - Example: "fix(s3): handle bucket versioning"

4. **Test before pushing**
   - Build Docker image locally
   - Run basic smoke tests
   - Verify S3 service starts

5. **Monitor GitHub Actions**
   - Check sync workflow results
   - Address failures promptly
   - Review build logs

## Contributing

When adding new S3 dependencies:

1. Add the files to your feature branch
2. Merge to main
3. Update manifest:
   ```bash
   python3 scripts/minimal-s3/identify_files.py --output scripts/minimal-s3/manifest.json
   git add scripts/minimal-s3/manifest.json
   git commit -m "Update minimal-s3 manifest for new dependencies"
   ```
4. Sync will happen automatically via GitHub Actions

## FAQ

**Q: Can I use the minimal-s3 branch for development?**
A: It's possible, but not recommended. Development should happen on main or feature branches. The minimal-s3 branch is optimized for deployment.

**Q: How often should I sync?**
A: GitHub Actions syncs automatically. Manual sync is only needed for urgent fixes or when Actions are disabled.

**Q: What if I need files not in the manifest?**
A: Two options:
1. Add them to main, regenerate manifest, and sync
2. Use the full repository instead

**Q: Can I create multiple minimal branches (SQS, Lambda, etc.)?**
A: Yes! Copy the scripts, modify the Dockerfile reference, and use different branch names.

**Q: Does the minimal branch share history with main?**
A: No, it's an orphan branch. This keeps the clone smaller and history cleaner.

## See Also

- [S3 Image Documentation](../../S3-IMAGE.md)
- [Docker Documentation](../../DOCKER.md)
- [Contributing Guide](../../docs/CONTRIBUTING.md)
