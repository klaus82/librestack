"""
Configuration File Analyzer.
"""
try:
    import tomllib  # Python 3.11+
except ModuleNotFoundError:
    try:
        import tomli as tomllib  # Fallback for older Python
    except ModuleNotFoundError:
        tomllib = None  # No TOML support

from pathlib import Path
from typing import Set, Dict, Any, Optional


class ConfigAnalyzer:
    """Analyze configuration files for dependencies."""
    
    def __init__(self, repo_root: Path, verbose: bool = False):
        """
        Initialize analyzer.
        
        Args:
            repo_root: Repository root directory
            verbose: Enable verbose output
        """
        self.repo_root = repo_root
        self.verbose = verbose
        self.files: Set[Path] = set()
    
    def analyze_pyproject_toml(self, pyproject_path: Path) -> Set[Path]:
        """
        Analyze pyproject.toml for project dependencies.
        
        Args:
            pyproject_path: Path to pyproject.toml
            
        Returns:
            Set of configuration files required
        """
        self.files = set()
        
        if not pyproject_path.exists():
            return self.files
        
        # Add pyproject.toml itself
        try:
            rel_path = pyproject_path.relative_to(self.repo_root)
            self.files.add(rel_path)
        except ValueError:
            pass
        
        # Parse and check for referenced files (if TOML support available)
        if tomllib is None:
            if self.verbose:
                import sys
                print(f"    Warning: TOML parsing not available (install tomli for Python < 3.11)", file=sys.stderr)
            return self.files
        
        try:
            with open(pyproject_path, 'rb') as f:
                config = tomllib.load(f)
            
            # Check for setuptools configuration
            if 'tool' in config and 'setuptools' in config['tool']:
                self._analyze_setuptools_config(config['tool']['setuptools'])
            
            # Check for build-system
            if 'build-system' in config:
                # Add any referenced build files
                pass
            
        except Exception as e:
            if self.verbose:
                import sys
                print(f"    Warning: Error parsing {pyproject_path}: {e}", file=sys.stderr)
        
        return self.files
    
    def _analyze_setuptools_config(self, setuptools_config: Dict[str, Any]):
        """
        Analyze setuptools configuration for file references.
        
        Args:
            setuptools_config: Setuptools section from pyproject.toml
        """
        # Check for package-data
        if 'package-data' in setuptools_config:
            # These are typically data files within packages
            pass
        
        # Check for data-files
        if 'data-files' in setuptools_config:
            for file_spec in setuptools_config['data-files']:
                # Add referenced files
                pass
    
    def analyze_manifest(self, manifest_path: Path) -> Set[Path]:
        """
        Analyze MANIFEST.in for included files.
        
        Args:
            manifest_path: Path to MANIFEST.in
            
        Returns:
            Set of files specified in manifest
        """
        manifest_files = set()
        
        if not manifest_path.exists():
            return manifest_files
        
        # Add MANIFEST.in itself
        try:
            rel_path = manifest_path.relative_to(self.repo_root)
            manifest_files.add(rel_path)
        except ValueError:
            pass
        
        # Parse MANIFEST.in
        try:
            with open(manifest_path, 'r') as f:
                for line in f:
                    line = line.strip()
                    if not line or line.startswith('#'):
                        continue
                    
                    # Parse include/exclude directives
                    self._parse_manifest_line(line, manifest_files)
        
        except Exception as e:
            if self.verbose:
                import sys
                print(f"    Warning: Error parsing {manifest_path}: {e}", file=sys.stderr)
        
        return manifest_files
    
    def _parse_manifest_line(self, line: str, files: Set[Path]):
        """
        Parse a single MANIFEST.in line and add matching files.
        
        Args:
            line: Line from MANIFEST.in
            files: Set to add matching files to
        """
        parts = line.split()
        if len(parts) < 2:
            return
        
        command = parts[0]
        patterns = parts[1:]
        
        if command in ['include', 'global-include']:
            # Add matching files
            for pattern in patterns:
                self._add_glob_matches(pattern, files)
        
        elif command in ['recursive-include']:
            # recursive-include dirname pattern
            if len(patterns) >= 2:
                dirname = patterns[0]
                for pattern in patterns[1:]:
                    full_pattern = f"{dirname}/**/{pattern}"
                    self._add_glob_matches(full_pattern, files)
        
        elif command == 'graft':
            # Include all files in a directory tree
            if patterns:
                dirname = patterns[0]
                self._add_tree(dirname, files)
    
    def _add_glob_matches(self, pattern: str, files: Set[Path]):
        """
        Add files matching a glob pattern.
        
        Args:
            pattern: Glob pattern
            files: Set to add matches to
        """
        for match in self.repo_root.glob(pattern):
            if match.is_file():
                try:
                    rel_path = match.relative_to(self.repo_root)
                    files.add(rel_path)
                except ValueError:
                    pass
    
    def _add_tree(self, dirname: str, files: Set[Path]):
        """
        Add all files in a directory tree.
        
        Args:
            dirname: Directory name
            files: Set to add files to
        """
        dir_path = self.repo_root / dirname
        if dir_path.is_dir():
            for item in dir_path.rglob('*'):
                if item.is_file():
                    try:
                        rel_path = item.relative_to(self.repo_root)
                        files.add(rel_path)
                    except ValueError:
                        pass
