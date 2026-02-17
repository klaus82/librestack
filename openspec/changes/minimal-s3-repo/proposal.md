## Why

The current LibreStack repository contains the full codebase for all AWS services and extensive test suites, making it large and complex. For users who only need the S3 service, this creates unnecessary overhead. A minimal repository branch containing only the files strictly necessary to build the S3 Docker image would enable faster cloning, simpler CI/CD pipelines, and easier deployment for S3-only use cases.

## What Changes

- Analyze and document the complete dependency tree for `Dockerfile.s3` build
- Create a specification for the minimal file set required for S3 image building
- Define a branch strategy for maintaining a minimal S3-only repository
- Document the relationship between minimal branch and main repository
- Provide tooling or automation to keep the minimal branch synchronized

## Capabilities

### New Capabilities

- `minimal-file-identification`: System to identify and document all files strictly required for building the S3 Docker image, including direct and transitive dependencies
- `minimal-branch-management`: Strategy and tooling for creating and maintaining a dedicated branch or repository containing only the minimal file set for S3 image builds

### Modified Capabilities

<!-- No existing capabilities are being modified -->

## Impact

**Files affected:**
- All files referenced by `Dockerfile.s3` (direct and indirect)
- Build scripts: `build-s3.sh`, `bin/docker-entrypoint.sh`, `bin/localstack-supervisor`
- Configuration: `pyproject.toml`, `Makefile`, `plux.ini`, `requirements-base-runtime.txt`
- Core source: `localstack-core/` (S3 service and dependencies only)
- Documentation: `S3-IMAGE.md`, `docker-compose-s3.yml`

**Systems affected:**
- Repository structure and branching strategy
- CI/CD workflows (potential new workflow for minimal branch)
- Documentation and onboarding for S3-only users

**Benefits:**
- Significantly reduced repository size for S3-only users
- Faster clone times and CI builds
- Clearer separation of concerns
- Easier maintenance for S3-specific changes
