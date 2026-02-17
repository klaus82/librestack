"""
Python Import Analyzer using AST to trace dependencies.
"""
import ast
import sys
from pathlib import Path
from typing import Set, List, Optional, Dict


class PythonImportAnalyzer:
    """Analyze Python files to extract import dependencies."""
    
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
        self.visited: Set[Path] = set()  # Track visited to avoid circular imports
        self.module_cache: Dict[str, Optional[Path]] = {}  # Cache module resolutions
        
    def analyze_file(self, python_file: Path) -> Set[Path]:
        """
        Analyze a Python file and trace all its dependencies.
        
        Args:
            python_file: Path to Python file to analyze
            
        Returns:
            Set of all Python files this file depends on
        """
        self.files = set()
        self.visited = set()
        self._trace_imports(python_file)
        return self.files
    
    def analyze_entry_points(self, entry_points: List[Path]) -> Set[Path]:
        """
        Analyze multiple entry points and their dependencies.
        
        Args:
            entry_points: List of Python files to start analysis from
            
        Returns:
            Set of all Python files required
        """
        self.files = set()
        self.visited = set()
        
        for entry_point in entry_points:
            if self.verbose:
                print(f"  Analyzing entry point: {entry_point}", file=sys.stderr)
            self._trace_imports(entry_point)
        
        return self.files
    
    def _trace_imports(self, python_file: Path):
        """
        Recursively trace imports from a Python file.
        
        Args:
            python_file: Python file to analyze
        """
        # Normalize path
        if not python_file.is_absolute():
            python_file = self.repo_root / python_file
        
        # Skip if already visited (circular dependency)
        if python_file in self.visited:
            return
        
        self.visited.add(python_file)
        
        # Skip if file doesn't exist
        if not python_file.exists():
            if self.verbose:
                print(f"    Warning: File not found: {python_file}", file=sys.stderr)
            return
        
        # Add file to results
        try:
            rel_path = python_file.relative_to(self.repo_root)
            self.files.add(rel_path)
        except ValueError:
            # File is outside repo root
            return
        
        # Parse file and extract imports
        try:
            with open(python_file, 'r', encoding='utf-8') as f:
                tree = ast.parse(f.read(), filename=str(python_file))
        except SyntaxError as e:
            if self.verbose:
                print(f"    Warning: Syntax error in {python_file}: {e}", file=sys.stderr)
            return
        except Exception as e:
            if self.verbose:
                print(f"    Warning: Error parsing {python_file}: {e}", file=sys.stderr)
            return
        
        # Extract imports
        for node in ast.walk(tree):
            if isinstance(node, ast.Import):
                for alias in node.names:
                    self._resolve_import(alias.name, python_file)
            
            elif isinstance(node, ast.ImportFrom):
                if node.module:
                    self._resolve_import(node.module, python_file, node.level)
    
    def _resolve_import(self, module_name: str, source_file: Path, level: int = 0):
        """
        Resolve an import to a file path and trace it.
        
        Args:
            module_name: Module name (e.g., 'localstack.services.s3')
            source_file: File containing the import
            level: Relative import level (0 for absolute)
        """
        # Check cache first
        cache_key = f"{module_name}:{level}:{source_file}"
        if cache_key in self.module_cache:
            cached = self.module_cache[cache_key]
            if cached:
                self._trace_imports(cached)
            return
        
        resolved = None
        
        if level > 0:
            # Relative import
            resolved = self._resolve_relative_import(module_name, source_file, level)
        else:
            # Absolute import
            resolved = self._resolve_absolute_import(module_name)
        
        # Cache result
        self.module_cache[cache_key] = resolved
        
        # Trace resolved module
        if resolved:
            self._trace_imports(resolved)
    
    def _resolve_absolute_import(self, module_name: str) -> Optional[Path]:
        """
        Resolve an absolute import to a file path.
        
        Args:
            module_name: Module name (e.g., 'localstack.services.s3')
            
        Returns:
            Path to module file, or None if not in repo
        """
        # Check if it's a stdlib or external module
        if module_name.split('.')[0] not in ['localstack', 'librestack']:
            return None
        
        # Convert module name to path
        parts = module_name.split('.')
        
        # Handle top-level package (e.g., 'localstack')
        if len(parts) <= 1:
            init_file = self.repo_root / 'localstack-core' / 'localstack' / '__init__.py'
            if init_file.exists():
                return init_file
            return None
        
        # Try to find the module file
        # Check for package (__init__.py)
        package_path = self.repo_root / 'localstack-core' / 'localstack' / Path(*parts[1:]) / '__init__.py'
        if package_path.exists():
            return package_path
        
        # Check for module file
        module_file = Path(*parts[1:]).with_suffix('.py')
        module_path = self.repo_root / 'localstack-core' / 'localstack' / module_file
        if module_path.exists():
            return module_path
        
        # Try without localstack-core prefix
        package_path = self.repo_root / 'localstack' / Path(*parts[1:]) / '__init__.py'
        if package_path.exists():
            return package_path
        
        module_file = Path(*parts[1:]).with_suffix('.py')
        module_path = self.repo_root / 'localstack' / module_file
        if module_path.exists():
            return module_path
        
        return None
    
    def _resolve_relative_import(self, module_name: str, source_file: Path, level: int) -> Optional[Path]:
        """
        Resolve a relative import to a file path.
        
        Args:
            module_name: Module name (can be empty for 'from . import x')
            source_file: File containing the import
            level: Number of dots (1 for '.', 2 for '..', etc.)
            
        Returns:
            Path to module file, or None if not found
        """
        # Get source package directory
        source_dir = source_file.parent
        
        # Go up 'level' directories
        for _ in range(level):
            source_dir = source_dir.parent
        
        if not module_name:
            # from . import x -> look in source_dir/__init__.py
            init_file = source_dir / '__init__.py'
            if init_file.exists():
                return init_file
            return None
        
        # Resolve relative to source_dir
        parts = module_name.split('.')
        
        # Check for package
        package_path = source_dir / Path(*parts) / '__init__.py'
        if package_path.exists():
            return package_path
        
        # Check for module
        module_file = Path(*parts).with_suffix('.py')
        module_path = source_dir / module_file
        if module_path.exists():
            return module_path
        
        return None
    
    def add_package_files(self, package_path: Path):
        """
        Add all __init__.py files in parent directories of a package.
        
        Args:
            package_path: Path to a Python file in a package
        """
        current = package_path.parent
        
        while current != self.repo_root and current.parent != self.repo_root:
            init_file = current / '__init__.py'
            if init_file.exists():
                try:
                    rel_path = init_file.relative_to(self.repo_root)
                    self.files.add(rel_path)
                except ValueError:
                    break
            current = current.parent
