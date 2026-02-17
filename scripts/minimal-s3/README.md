# Minimal S3 Repository Tooling

This directory contains tools for managing the minimal S3-only repository branch.

## Files

- **identify_files.py** - Main script to identify all files required for S3 Docker image
- **dockerfile_parser.py** - Parser for extracting dependencies from Dockerfile
- **python_analyzer.py** - AST-based Python import dependency analyzer
- **config_analyzer.py** - Analyzer for configuration files (pyproject.toml, MANIFEST.in)

## Usage

### Identify Required Files

```bash
# Generate manifest to stdout
./identify_files.py --verbose

# Save manifest to file
./identify_files.py --output manifest.json --verbose

# Generate simple file list
./identify_files.py --format list --output files.txt

# Analyze different Dockerfile
./identify_files.py --dockerfile Dockerfile.custom
```

### Command-Line Options

- `--dockerfile PATH` - Path to Dockerfile to analyze (default: Dockerfile.s3)
- `--output PATH` - Output path for manifest (default: stdout)
- `--format {json,list}` - Output format (default: json)
- `--repo-root PATH` - Repository root directory (default: current directory)
- `--verbose, -v` - Enable verbose output

## Output Format

### JSON Format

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
  "total_count": 1234
}
```

### List Format

Simple newline-separated list of file paths, one per line.

## How It Works

The tool performs a multi-stage analysis:

1. **Dockerfile Analysis** - Parses Dockerfile.s3 to extract all files referenced in ADD/COPY instructions
2. **Python Dependency Tracing** - Uses AST to trace all Python imports starting from S3 service entry points
3. **Configuration Analysis** - Analyzes pyproject.toml and MANIFEST.in for additional dependencies
4. **Essential Files** - Adds critical build files (README, LICENSE, setup files, etc.)

## Limitations

- Does not analyze C extensions or binary dependencies
- Assumes standard LocalStack project structure
- May include some unnecessary files (false positives preferred over missing dependencies)
