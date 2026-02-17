## ADDED Requirements

### Requirement: Initial branch creation

The system SHALL create a new Git branch named `minimal-s3` containing only files identified in the minimal file manifest.

#### Scenario: Create branch from main

- **WHEN** initiating minimal branch setup
- **THEN** a new branch `minimal-s3` SHALL be created from the latest main branch commit

#### Scenario: Filter files during creation

- **WHEN** creating the minimal branch
- **THEN** only files listed in `minimal-files.txt` SHALL be present in the branch

#### Scenario: Preserve git history

- **WHEN** filtering files to create minimal branch
- **THEN** git commit history for included files SHALL be preserved

### Requirement: Branch synchronization workflow

The system SHALL automatically synchronize changes from main branch to minimal-s3 branch when relevant files are modified.

#### Scenario: Trigger on main branch push

- **WHEN** a commit is pushed to the main branch
- **THEN** a GitHub Action workflow SHALL be triggered to evaluate synchronization needs

#### Scenario: Identify relevant commits

- **WHEN** synchronization workflow runs
- **THEN** only commits that modify files in the minimal file set SHALL be considered for cherry-picking

#### Scenario: Cherry-pick relevant commits

- **WHEN** relevant commits are identified
- **THEN** they SHALL be cherry-picked to the minimal-s3 branch in chronological order

### Requirement: Conflict resolution handling

The system SHALL handle merge conflicts during synchronization and provide clear remediation paths.

#### Scenario: Detect cherry-pick conflicts

- **WHEN** a cherry-pick operation fails due to conflicts
- **THEN** the system SHALL abort the cherry-pick and document the conflict

#### Scenario: Create conflict notification

- **WHEN** a cherry-pick conflict occurs
- **THEN** a GitHub Issue SHALL be automatically created with conflict details and resolution instructions

#### Scenario: Maintain sync state across failures

- **WHEN** a synchronization partially fails
- **THEN** `.minimal-sync-state` file SHALL be updated to track the last successfully synced commit

### Requirement: Branch protection rules

The system SHALL enforce rules that prevent direct modifications to the minimal-s3 branch.

#### Scenario: Protect minimal branch from direct pushes

- **WHEN** branch protection is configured
- **THEN** direct pushes to minimal-s3 branch SHALL be blocked for all users

#### Scenario: Require automation for updates

- **WHEN** branch protection is configured
- **THEN** only the GitHub Actions bot SHALL have permission to push to minimal-s3 branch

#### Scenario: Block pull requests to minimal branch

- **WHEN** a user attempts to create a PR targeting minimal-s3
- **THEN** the system SHALL reject it with a message explaining changes must go through main

### Requirement: Minimal branch documentation

The system SHALL provide clear documentation in the minimal-s3 branch explaining its purpose and usage.

#### Scenario: Include README for minimal branch

- **WHEN** the minimal-s3 branch is created
- **THEN** a `README-MINIMAL.md` file SHALL be added explaining the branch is auto-generated

#### Scenario: Document contribution process

- **WHEN** README-MINIMAL.md is created
- **THEN** it SHALL include instructions that all contributions must be made to the main branch

#### Scenario: Link to full repository

- **WHEN** README-MINIMAL.md is created
- **THEN** it SHALL include a link to the main branch and full repository documentation

### Requirement: Sync state tracking

The system SHALL maintain persistent state about branch synchronization status.

#### Scenario: Track last synced commit

- **WHEN** synchronization completes successfully
- **THEN** `.minimal-sync-state` SHALL be updated with the SHA of the last main branch commit that was processed

#### Scenario: Track sync timestamp

- **WHEN** synchronization runs
- **THEN** `.minimal-sync-state` SHALL include the timestamp of the last successful sync

#### Scenario: Detect sync drift

- **WHEN** synchronization is delayed or failing
- **THEN** the system SHALL calculate and report how many commits behind minimal-s3 is from main

### Requirement: Dependency manifest updates

The system SHALL detect when the minimal file set needs to be updated and regenerate the manifest.

#### Scenario: Detect Dockerfile changes

- **WHEN** `Dockerfile.s3` is modified in main
- **THEN** the synchronization workflow SHALL regenerate `minimal-files.txt`

#### Scenario: Detect dependency changes

- **WHEN** Python imports change in S3 service code
- **THEN** the file identification SHALL be re-run to update the manifest

#### Scenario: Sync manifest changes

- **WHEN** `minimal-files.txt` is updated
- **THEN** files added to the manifest SHALL be copied to minimal-s3 branch
- **AND** files removed from the manifest SHALL be deleted from minimal-s3 branch

### Requirement: Build verification in minimal branch

The system SHALL verify that the S3 Docker image builds successfully from the minimal-s3 branch.

#### Scenario: Run build tests on sync

- **WHEN** synchronization to minimal-s3 completes
- **THEN** a CI workflow SHALL attempt to build the S3 Docker image from the minimal branch

#### Scenario: Fail sync on build failure

- **WHEN** S3 image build fails in minimal-s3 branch
- **THEN** synchronization SHALL be marked as failed and an issue SHALL be created

#### Scenario: Test S3 functionality

- **WHEN** S3 image builds successfully
- **THEN** basic S3 operations (create bucket, put object, get object) SHALL be tested

### Requirement: Version tagging strategy

The system SHALL synchronize version tags from main branch to minimal-s3 branch when they represent S3-compatible releases.

#### Scenario: Mirror release tags

- **WHEN** a release tag (e.g., `v1.2.3`) is created on main branch
- **THEN** the same tag SHALL be created on the corresponding commit in minimal-s3 branch

#### Scenario: Skip pre-release tags

- **WHEN** a pre-release tag (e.g., `v1.2.3-beta`) is created
- **THEN** it SHALL NOT be automatically mirrored to minimal-s3 unless explicitly configured

#### Scenario: Tag synchronization validation

- **WHEN** a tag is mirrored to minimal-s3
- **THEN** the S3 image build SHALL be verified at that tag before pushing

### Requirement: Rollback capability

The system SHALL support rolling back synchronization changes if issues are detected.

#### Scenario: Revert failed sync

- **WHEN** a synchronization introduces a breaking change
- **THEN** the minimal-s3 branch SHALL be revertable to the previous working state

#### Scenario: Preserve rollback history

- **WHEN** a rollback is performed
- **THEN** the rollback operation SHALL be recorded in `.minimal-sync-state` with reason

#### Scenario: Manual rollback trigger

- **WHEN** an administrator triggers manual rollback
- **THEN** the system SHALL reset minimal-s3 to a specified commit SHA or tag
