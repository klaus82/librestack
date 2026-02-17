#!/usr/bin/env python3
"""
File Dependency Identification Tool for Minimal S3 Repository

This tool analyzes the Dockerfile.s3 and traces all dependencies to generate
a manifest of files required for building the S3-only Docker image.
"""
import argparse
import json
import sys
from pathlib import Path
from typing import Set, Dict, List, Optional

from dockerfile_parser import DockerfileParser
from python_analyzer import PythonImportAnalyzer
from config_analyzer import ConfigAnalyzer


def parse_args():
    """Parse command-line arguments."""
    parser = argparse.ArgumentParser(
        description="Identify all files required for S3-only LibreStack Docker image",
        formatter_class=argparse.RawDescriptionHelpFormatter,
    )
    parser.add_argument(
        "--dockerfile",
        type=Path,
        default=Path("Dockerfile.s3"),
        help="Path to Dockerfile to analyze (default: Dockerfile.s3)",
    )
    parser.add_argument(
        "--output",
        type=Path,
        default=None,
        help="Output path for manifest JSON (default: stdout)",
    )
    parser.add_argument(
        "--format",
        choices=["json", "list"],
        default="json",
        help="Output format (default: json)",
    )
    parser.add_argument(
        "--repo-root",
        type=Path,
        default=Path.cwd(),
        help="Repository root directory (default: current directory)",
    )
    parser.add_argument(
        "--verbose",
        "-v",
        action="store_true",
        help="Enable verbose output",
    )
    return parser.parse_args()


def identify_python_entry_points(repo_root: Path, verbose: bool = False) -> List[Path]:
    """
    Identify Python entry points for S3 service.
    
    Args:
        repo_root: Repository root directory
        verbose: Enable verbose output
        
    Returns:
        List of Python entry point files
    """
    entry_points = []
    
    # Main S3 service provider
    s3_provider = repo_root / "localstack-core" / "localstack" / "services" / "s3" / "provider.py"
    if s3_provider.exists():
        entry_points.append(s3_provider)
    
    # S3 models
    s3_models = repo_root / "localstack-core" / "localstack" / "services" / "s3" / "models.py"
    if s3_models.exists():
        entry_points.append(s3_models)
    
    # Core imports
    core_files = [
        "localstack-core/localstack/config.py",
        "localstack-core/localstack/constants.py",
        "localstack-core/localstack/plugins.py",
    ]
    
    for core_file in core_files:
        path = repo_root / core_file
        if path.exists():
            entry_points.append(path)
    
    if verbose:
        print(f"Found {len(entry_points)} Python entry points", file=sys.stderr)
    
    return entry_points


def collect_all_files(args) -> Set[Path]:
    """
    Collect all required files for S3 Docker image.
    
    Args:
        args: Parsed command-line arguments
        
    Returns:
        Set of all required files
    """
    all_files: Set[Path] = set()
    
    # 1. Parse Dockerfile
    if args.verbose:
        print("Step 1: Parsing Dockerfile...", file=sys.stderr)
    
    dockerfile_parser = DockerfileParser(
        args.dockerfile if args.dockerfile.is_absolute() else args.repo_root / args.dockerfile,
        args.repo_root
    )
    dockerfile_files = dockerfile_parser.parse()
    all_files.update(dockerfile_files)
    
    if args.verbose:
        print(f"  Found {len(dockerfile_files)} files from Dockerfile", file=sys.stderr)
    
    # 2. Analyze Python dependencies
    if args.verbose:
        print("Step 2: Analyzing Python dependencies...", file=sys.stderr)
    
    python_analyzer = PythonImportAnalyzer(args.repo_root, args.verbose)
    entry_points = identify_python_entry_points(args.repo_root, args.verbose)
    python_files = python_analyzer.analyze_entry_points(entry_points)
    all_files.update(python_files)
    
    if args.verbose:
        print(f"  Found {len(python_files)} Python files", file=sys.stderr)
    
    # 3. Analyze configuration files
    if args.verbose:
        print("Step 3: Analyzing configuration files...", file=sys.stderr)
    
    config_analyzer = ConfigAnalyzer(args.repo_root, args.verbose)
    
    # pyproject.toml
    pyproject = args.repo_root / "pyproject.toml"
    if pyproject.exists():
        config_files = config_analyzer.analyze_pyproject_toml(pyproject)
        all_files.update(config_files)
        if args.verbose:
            print(f"  Found {len(config_files)} files from pyproject.toml", file=sys.stderr)
    
    # MANIFEST.in
    manifest = args.repo_root / "MANIFEST.in"
    if manifest.exists():
        manifest_files = config_analyzer.analyze_manifest(manifest)
        all_files.update(manifest_files)
        if args.verbose:
            print(f"  Found {len(manifest_files)} files from MANIFEST.in", file=sys.stderr)
    
    # 4. Add essential build files
    if args.verbose:
        print("Step 4: Adding essential build files...", file=sys.stderr)
    
    essential_files = [
        "README.md",
        "LICENSE.txt",
        "setup.py",
        "setup.cfg",
        "pyproject.toml",
        "MANIFEST.in",
        "requirements-base-runtime.txt",
        "requirements-basic.txt",
        "Makefile",
        ".gitignore",
        "bin/docker-entrypoint.sh",
        "bin/docker-helper.sh",
        "docker-compose-s3.yml",
        "build-s3.sh",
        "S3-IMAGE.md",
    ]
    
    for essential in essential_files:
        path = args.repo_root / essential
        if path.exists():
            try:
                rel_path = path.relative_to(args.repo_root)
                all_files.add(rel_path)
            except ValueError:
                pass
    
    return all_files


def main():
    """Main entry point."""
    args = parse_args()
    
    if args.verbose:
        print(f"Analyzing Dockerfile: {args.dockerfile}", file=sys.stderr)
        print(f"Repository root: {args.repo_root}", file=sys.stderr)
        print("=" * 60, file=sys.stderr)
    
    # Collect all files
    all_files = collect_all_files(args)
    
    # Sort files for consistent output
    sorted_files = sorted([str(f) for f in all_files])
    
    if args.verbose:
        print("=" * 60, file=sys.stderr)
        print(f"Total files identified: {len(sorted_files)}", file=sys.stderr)
    
    # Create manifest
    manifest = {
        "version": "1.0",
        "dockerfile": str(args.dockerfile),
        "files": sorted_files,
        "total_count": len(sorted_files),
    }
    
    # Output results
    if args.format == "json":
        output_data = json.dumps(manifest, indent=2)
    else:
        output_data = "\n".join(sorted_files)
    
    if args.output:
        args.output.write_text(output_data)
        if args.verbose:
            print(f"Manifest written to: {args.output}", file=sys.stderr)
    else:
        print(output_data)
    
    return 0


if __name__ == "__main__":
    sys.exit(main())
