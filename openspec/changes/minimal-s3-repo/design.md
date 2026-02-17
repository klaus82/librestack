## Context

LibreStack currently maintains all AWS service implementations in a monolithic repository. The `Dockerfile.s3` already exists as a minimal S3-only image variant, but the repository still contains the full codebase. Users who only need S3 must clone the entire repository (~500MB+), including tests, documentation, and code for 80+ other AWS services.

The existing build infrastructure includes:
- `Dockerfile.s3` - minimal S3 dockerfile
- `requirements-base-runtime.txt` - minimal Python dependencies
- `build-s3.sh` - build script for S3 image
- `docker-compose-s3.yml` - compose file for S3 service

The challenge is identifying all transitive dependencies and maintaining them as a separate distributable unit.

## Goals / Non-Goals

**Goals:**

- Provide a comprehensive, automatically-generated list of all files required to build the S3 Docker image
- Create a dedicated Git branch (`minimal-s3`) containing only necessary files
- Establish an automated process to keep the minimal branch synchronized with main
- Reduce clone size by 70-80% for S3-only users
- Enable faster CI/CD cycles for S3-specific changes

**Non-Goals:**

- Creating a separate repository (maintain as branch within same repo for easier sync)
- Modifying the core S3 implementation or Python module structure
- Supporting live switching between full and minimal setups
- Providing minimal branches for other services (S3 only for now)

## Decisions

### Decision 1: Branch-based approach vs. separate repository

**Choice:** Use a dedicated Git branch (`minimal-s3`) within the existing repository.

**Rationale:**
- Easier synchronization with main branch using automated tooling
- Maintains single source of truth for code
- Simpler CI/CD integration (one repo, multiple workflows)
- Preserves git history and attribution

**Alternatives considered:**
- Separate repository with git subtree: More complex sync, harder to contribute back
- Monorepo with sparse checkout: Requires user configuration, less discoverable

### Decision 2: File identification approach

**Choice:** Build a dependency analyzer that traces all file references from `Dockerfile.s3`.

**Approach:**
1. Parse `Dockerfile.s3` for all `ADD`, `COPY`, and referenced files
2. Analyze `pyproject.toml` for S3-specific entry points and imports
3. Perform Python AST analysis on `localstack-core/localstack/services/s3/` to find all import dependencies
4. Trace transitive dependencies through the core framework packages
5. Include all git metadata, README, LICENSE, and root config files

**Output:** Generate a `minimal-files.txt` manifest listing all required files.

**Rationale:**
- Automated approach ensures accuracy and repeatability
- Can be re-run as dependencies change
- Provides audit trail of why each file is included

**Alternatives considered:**
- Manual curation: Error-prone, hard to maintain
- Docker build analysis: Misses development-time dependencies

### Decision 3: Synchronization strategy

**Choice:** Automated GitHub Action that runs on push to main, cherry-picks relevant changes to `minimal-s3` branch.

**Mechanism:**
1. On push to main, trigger workflow
2. Run file identification tool to get current minimal file set
3. Check out `minimal-s3` branch
4. For each commit in main since last sync:
   - If commit touches any file in minimal set, cherry-pick it
   - If commit adds new dependencies, update minimal-files.txt
5. Push updated `minimal-s3` branch

**Conflict resolution:**
- If cherry-pick fails, create an issue for manual intervention
- Maintain a `.minimal-sync-state` file tracking last synced commit

**Rationale:**
- Keeps minimal branch up-to-date automatically
- Preserves commit history for relevant changes
- Avoids need for manual branch management

**Alternatives considered:**
- Scheduled full rebuild: Loses commit history granularity
- Manual sync: Too error-prone and time-consuming
- Subtree merge: More complex git history, harder to understand

### Decision 4: Branch structure

**Choice:** `minimal-s3` branch contains only the minimal file set, no `.github/workflows/` for sync (those stay in main).

**Structure:**
```
minimal-s3 branch:
├── Dockerfile.s3
├── build-s3.sh
├── docker-compose-s3.yml
├── S3-IMAGE.md
├── README-MINIMAL.md (explains this is minimal branch)
├── requirements-base-runtime.txt
├── pyproject.toml (modified to include only base-runtime)
├── Makefile (filtered to S3-relevant targets)
├── plux.ini
├── bin/
│   ├── docker-entrypoint.sh
│   ├── hosts
│   └── localstack-supervisor
└── localstack-core/
    └── localstack/
        ├── (S3 service and framework dependencies only)
```

**Rationale:**
- Clear separation: users cloning minimal-s3 get only what they need
- Reduced confusion: no irrelevant files or directories
- README-MINIMAL.md explains the branch purpose and links to main

## Risks / Trade-offs

**Risk: Dependency analysis might miss runtime-loaded files**
→ Mitigation: Test the minimal branch build in CI, add manual override list for edge cases

**Risk: Cherry-pick conflicts during sync**
→ Mitigation: Create GitHub issues automatically for manual resolution, maintain clear sync state

**Risk: Minimal branch diverges significantly from main**
→ Mitigation: Run sync workflow frequently (on every main push), monitor drift metrics

**Risk: Users might contribute to minimal branch directly**
→ Mitigation: Make minimal-s3 branch protected, add clear README explaining it's auto-generated, all changes must go through main

**Risk: Breaking changes in main could break S3 in minimal branch**
→ Mitigation: Run S3 image build tests in both main and minimal-s3 branches

**Trade-off: Maintenance overhead**
- Pro: Provides significant value for S3-only users
- Con: Requires maintaining sync tooling and monitoring branch health
- Decision: Worth it given the 70-80% size reduction benefit

**Trade-off: Split documentation**
- Pro: Minimal branch has focused, S3-specific docs
- Con: Need to maintain some docs in two places
- Decision: Keep core S3 docs in minimal, link to main for general LocalStack docs

## Migration Plan

### Phase 1: Development (Week 1-2)
1. Create file identification tool (Python script)
2. Run tool and generate initial `minimal-files.txt`
3. Create initial `minimal-s3` branch with filtered files
4. Verify S3 image builds successfully from minimal branch

### Phase 2: Automation (Week 2-3)
1. Create GitHub Action for branch synchronization
2. Test sync workflow with historical commits
3. Set up branch protection rules for `minimal-s3`
4. Add CI workflow to build and test S3 image from minimal branch

### Phase 3: Documentation & Launch (Week 3-4)
1. Create `README-MINIMAL.md` for minimal branch
2. Update main README with link to minimal branch
3. Add documentation to S3-IMAGE.md about minimal branch option
4. Announce minimal branch availability

### Rollback Strategy
- Minimal branch is additive (doesn't affect main)
- If sync issues occur, disable GitHub Action and fix manually
- Can delete minimal branch without affecting main
- Users on main branch are unaffected

## Open Questions

1. **Should we use git sparse-checkout config instead of a separate branch?**
   - Consideration: Might be more "git native" but requires user configuration
   - Decision needed: After prototyping both approaches

2. **How to handle version tagging on minimal branch?**
   - Option A: Mirror all version tags from main
   - Option B: Use separate versioning (e.g., `s3-v1.0.0`)
   - Decision needed: Before phase 3

3. **Should minimal-files.txt be committed to main or only to minimal branch?**
   - Consideration: Having it in main makes the tool more transparent but adds a file most users don't need
   - Decision needed: During phase 1 implementation
