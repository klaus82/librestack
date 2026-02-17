## ADDED Requirements

### Requirement: Dockerfile dependency analysis

The system SHALL analyze `Dockerfile.s3` to identify all directly referenced files through ADD, COPY, and build argument instructions.

#### Scenario: Parse Dockerfile ADD instructions

- **WHEN** the analyzer processes `Dockerfile.s3`
- **THEN** all files and directories referenced in ADD instructions SHALL be included in the dependency list

#### Scenario: Parse Dockerfile COPY instructions

- **WHEN** the analyzer processes `Dockerfile.s3`
- **THEN** all files and directories referenced in COPY instructions SHALL be included in the dependency list

#### Scenario: Parse multi-stage build dependencies

- **WHEN** the analyzer encounters multi-stage builds in `Dockerfile.s3`
- **THEN** files referenced in all build stages SHALL be included in the dependency list

### Requirement: Python dependency tracing

The system SHALL trace all Python import dependencies starting from the S3 service implementation to identify required source files.

#### Scenario: Trace S3 service imports

- **WHEN** analyzing `localstack-core/localstack/services/s3/`
- **THEN** all Python modules imported directly or transitively SHALL be identified and included

#### Scenario: Identify core framework dependencies

- **WHEN** tracing Python imports from S3 service
- **THEN** all required core framework modules (http, aws, runtime) SHALL be included

#### Scenario: Exclude test files

- **WHEN** tracing Python dependencies
- **THEN** files in `tests/` directories SHALL be excluded from the minimal file set

### Requirement: Configuration file analysis

The system SHALL identify all configuration files required for building and running the S3 Docker image.

#### Scenario: Include Python package configuration

- **WHEN** analyzing build requirements
- **THEN** `pyproject.toml`, `setup.cfg`, and `MANIFEST.in` SHALL be included if they exist

#### Scenario: Include build configuration

- **WHEN** analyzing build requirements
- **THEN** `Makefile`, `plux.ini`, and `requirements-base-runtime.txt` SHALL be included

#### Scenario: Include Docker compose files

- **WHEN** analyzing deployment requirements
- **THEN** `docker-compose-s3.yml` SHALL be included

### Requirement: Manifest file generation

The system SHALL generate a `minimal-files.txt` manifest listing all identified dependencies in a deterministic order.

#### Scenario: Generate sorted manifest

- **WHEN** all dependencies have been identified
- **THEN** a `minimal-files.txt` file SHALL be created with one file path per line in alphabetical order

#### Scenario: Include metadata in manifest

- **WHEN** generating the manifest
- **THEN** the file SHALL include a header comment with generation date and total file count

#### Scenario: Validate all paths exist

- **WHEN** writing paths to the manifest
- **THEN** the system SHALL verify each path exists in the repository and fail if any path is invalid

### Requirement: Essential metadata inclusion

The system SHALL automatically include essential repository metadata files regardless of explicit references.

#### Scenario: Include license and documentation

- **WHEN** generating the minimal file set
- **THEN** `LICENSE.txt`, `README.md`, and `S3-IMAGE.md` SHALL be included

#### Scenario: Include git configuration

- **WHEN** generating the minimal file set
- **THEN** `.gitignore` and `.gitattributes` SHALL be included if they exist

#### Scenario: Include GitHub workflows for S3

- **WHEN** generating the minimal file set
- **THEN** `.github/workflows/build-push-s3-image.yml` SHALL be included

### Requirement: Transitive dependency resolution

The system SHALL recursively resolve all transitive dependencies until no new files are discovered.

#### Scenario: Resolve nested imports

- **WHEN** a Python file imports another local module
- **THEN** the system SHALL recursively analyze that module and its dependencies

#### Scenario: Detect circular dependencies

- **WHEN** circular import dependencies are encountered
- **THEN** the system SHALL handle them gracefully and include each file only once

#### Scenario: Completion criteria

- **WHEN** running dependency analysis
- **THEN** the system SHALL continue until no new files are discovered in an iteration

### Requirement: Manual override support

The system SHALL support a manual override file to include or exclude specific files from the automated analysis.

#### Scenario: Force include files

- **WHEN** an override file specifies force-include paths
- **THEN** those files SHALL be added to the manifest even if not detected by automated analysis

#### Scenario: Force exclude files

- **WHEN** an override file specifies force-exclude paths
- **THEN** those files SHALL be removed from the manifest even if detected by automated analysis

#### Scenario: Override file format

- **WHEN** reading the override file
- **THEN** it SHALL support `+file/path` syntax for includes and `-file/path` syntax for excludes

### Requirement: Verification and validation

The system SHALL provide mechanisms to verify that the identified file set is sufficient to build the S3 Docker image.

#### Scenario: Test build with minimal file set

- **WHEN** the manifest is generated
- **THEN** the system SHALL provide a command to test building the S3 Docker image using only the identified files

#### Scenario: Report missing dependencies

- **WHEN** a test build fails due to missing files
- **THEN** the system SHALL report which files were accessed but not in the manifest

#### Scenario: Size reduction metrics

- **WHEN** the manifest is generated
- **THEN** the system SHALL report the total size of included files and percentage reduction from full repository
