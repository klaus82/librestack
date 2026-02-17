## 1. File Identification Tool Setup

- [ ] 1.1 Create `scripts/minimal-s3/` directory for tooling
- [ ] 1.2 Create `scripts/minimal-s3/identify_files.py` Python script
- [ ] 1.3 Add argparse CLI interface with `--output` and `--validate` flags
- [ ] 1.4 Add requirements for AST parsing (no external deps needed, use stdlib)

## 2. Dockerfile Dependency Parser

- [ ] 2.1 Implement Dockerfile parser to extract ADD instructions
- [ ] 2.2 Implement Dockerfile parser to extract COPY instructions
- [ ] 2.3 Handle multi-stage build file references
- [ ] 2.4 Expand directory references to include all files within

## 3. Python Dependency Tracer

- [ ] 3.1 Implement AST-based Python import analyzer
- [ ] 3.2 Create function to trace imports from `localstack-core/localstack/services/s3/`
- [ ] 3.3 Recursively resolve transitive imports within localstack-core
- [ ] 3.4 Add filter to exclude `tests/` directories
- [ ] 3.5 Add circular dependency detection and handling

## 4. Configuration File Analysis

- [ ] 4.1 Add hardcoded list of required config files (pyproject.toml, Makefile, plux.ini, etc.)
- [ ] 4.2 Add logic to include `requirements-base-runtime.txt`
- [ ] 4.3 Add logic to include `docker-compose-s3.yml` and `build-s3.sh`
- [ ] 4.4 Add conditional inclusion for files that may not exist

## 5. Essential Metadata Inclusion

- [ ] 5.1 Add hardcoded list of essential files (LICENSE.txt, README.md, S3-IMAGE.md)
- [ ] 5.2 Add git config files (.gitignore, .gitattributes)
- [ ] 5.3 Add GitHub workflows (.github/workflows/build-push-s3-image.yml)
- [ ] 5.4 Add bin/ scripts (docker-entrypoint.sh, hosts, localstack-supervisor)

## 6. Manifest Generation

- [ ] 6.1 Implement deduplicated file set collection
- [ ] 6.2 Sort files alphabetically for deterministic output
- [ ] 6.3 Generate header comment with date and file count
- [ ] 6.4 Write to `minimal-files.txt`
- [ ] 6.5 Add path validation to ensure all files exist

## 7. Manual Override Support

- [ ] 7.1 Create `.minimal-s3-overrides` file format specification
- [ ] 7.2 Implement parser for `+file/path` (force include) syntax
- [ ] 7.3 Implement parser for `-file/path` (force exclude) syntax
- [ ] 7.4 Apply overrides after automated analysis

## 8. File Identification Validation

- [ ] 8.1 Add `--validate` mode that tests build with identified files
- [ ] 8.2 Create temporary directory with minimal file set
- [ ] 8.3 Run Docker build test in temporary directory
- [ ] 8.4 Report missing dependencies if build fails
- [ ] 8.5 Calculate and report size reduction metrics

## 9. Initial Minimal Branch Creation

- [ ] 9.1 Run file identification tool to generate `minimal-files.txt`
- [ ] 9.2 Review generated manifest for completeness
- [ ] 9.3 Create `minimal-s3` branch from main
- [ ] 9.4 Use git filter-branch or git-filter-repo to keep only files in manifest
- [ ] 9.5 Test build from minimal-s3 branch locally

## 10. Branch Documentation

- [ ] 10.1 Create `README-MINIMAL.md` for minimal-s3 branch
- [ ] 10.2 Document that branch is auto-generated
- [ ] 10.3 Add contribution instructions (changes go through main)
- [ ] 10.4 Add links to main branch and full documentation
- [ ] 10.5 Update main branch README with link to minimal-s3 branch

## 11. Sync State Tracking

- [ ] 11.1 Define `.minimal-sync-state` JSON format (lastSyncedCommit, timestamp, status)
- [ ] 11.2 Create initial `.minimal-sync-state` file in minimal-s3 branch
- [ ] 11.3 Add tooling to read/write sync state
- [ ] 11.4 Add drift calculation (commits behind main)

## 12. GitHub Actions Sync Workflow

- [ ] 12.1 Create `.github/workflows/sync-minimal-s3-branch.yml`
- [ ] 12.2 Add trigger on push to main branch
- [ ] 12.3 Add checkout step with full git history (fetch-depth: 0)
- [ ] 12.4 Add step to run file identification tool
- [ ] 12.5 Add step to detect changes to minimal-files.txt
- [ ] 12.6 Add step to checkout minimal-s3 branch

## 13. Commit Cherry-picking Logic

- [ ] 13.1 Implement logic to read last synced commit from .minimal-sync-state
- [ ] 13.2 Get list of commits between last sync and current HEAD on main
- [ ] 13.3 Filter commits that touch files in minimal-files.txt
- [ ] 13.4 Cherry-pick relevant commits to minimal-s3 in order
- [ ] 13.5 Update .minimal-sync-state after each successful cherry-pick

## 14. Conflict Resolution

- [ ] 14.1 Add try-catch for cherry-pick conflicts
- [ ] 14.2 Abort cherry-pick on conflict
- [ ] 14.3 Create GitHub Issue with conflict details
- [ ] 14.4 Include conflicting commit SHA and file list in issue
- [ ] 14.5 Mark sync as failed in .minimal-sync-state

## 15. Manifest Update Handling

- [ ] 15.1 Detect when minimal-files.txt changes
- [ ] 15.2 Compare old vs new manifest to find added/removed files
- [ ] 15.3 Copy newly added files to minimal-s3 branch
- [ ] 15.4 Delete removed files from minimal-s3 branch
- [ ] 15.5 Commit manifest changes with descriptive message

## 16. Build Verification in CI

- [ ] 16.1 Add job to sync workflow that builds S3 image from minimal-s3
- [ ] 16.2 Fail workflow if S3 build fails
- [ ] 16.3 Add basic S3 functionality tests (create bucket, put/get object)
- [ ] 16.4 Create GitHub Issue on build failure with error logs
- [ ] 16.5 Mark sync as failed if build fails

## 17. Branch Protection Configuration

- [ ] 17.1 Document required branch protection settings for minimal-s3
- [ ] 17.2 Block direct pushes to minimal-s3 (via branch protection rules)
- [ ] 17.3 Allow only GitHub Actions bot to push
- [ ] 17.4 Block pull requests targeting minimal-s3
- [ ] 17.5 Add branch protection setup to documentation

## 18. Version Tag Synchronization

- [ ] 18.1 Add workflow trigger on tag creation (tags/v*.*.*)
- [ ] 18.2 Find corresponding commit in minimal-s3 branch
- [ ] 18.3 Create same tag on minimal-s3 branch
- [ ] 18.4 Skip pre-release tags (tags with -alpha, -beta, etc.)
- [ ] 18.5 Verify build at tag before pushing tag

## 19. Rollback Capability

- [ ] 19.1 Create manual workflow dispatch for rollback
- [ ] 19.2 Accept target commit SHA or tag as input
- [ ] 19.3 Reset minimal-s3 branch to specified commit
- [ ] 19.4 Update .minimal-sync-state with rollback reason
- [ ] 19.5 Force push minimal-s3 branch after rollback

## 20. Testing and Documentation

- [ ] 20.1 Test file identification tool on current repository
- [ ] 20.2 Verify minimal-files.txt is complete and accurate
- [ ] 20.3 Test initial branch creation process
- [ ] 20.4 Test sync workflow with mock commits
- [ ] 20.5 Test conflict resolution path
- [ ] 20.6 Document tooling usage in scripts/minimal-s3/README.md
- [ ] 20.7 Update S3-IMAGE.md with minimal branch information
- [ ] 20.8 Create monitoring dashboard for sync health (optional)
