"""
Dockerfile Parser for extracting file dependencies.
"""
import re
from pathlib import Path
from typing import Set, List, Tuple, Optional


class DockerfileParser:
    """Parse Dockerfiles to extract file dependencies."""
    
    def __init__(self, dockerfile_path: Path, repo_root: Path):
        """
        Initialize parser.
        
        Args:
            dockerfile_path: Path to Dockerfile
            repo_root: Repository root directory
        """
        self.dockerfile_path = dockerfile_path
        self.repo_root = repo_root
        self.content = dockerfile_path.read_text()
        self.files: Set[Path] = set()
        
    def parse(self) -> Set[Path]:
        """
        Parse Dockerfile and extract all file dependencies.
        
        Returns:
            Set of Path objects for files referenced in Dockerfile
        """
        # Add the Dockerfile itself
        self.files.add(self.dockerfile_path.relative_to(self.repo_root))
        
        # Extract ADD/COPY instructions
        self._parse_copy_add_instructions()
        
        return self.files
    
    def _parse_copy_add_instructions(self):
        """Extract files from ADD and COPY instructions."""
        lines = self.content.splitlines()
        i = 0
        
        while i < len(lines):
            line = lines[i].strip()
            
            # Handle line continuations
            while line.endswith('\\') and i + 1 < len(lines):
                i += 1
                line = line[:-1] + ' ' + lines[i].strip()
            
            # Skip comments and empty lines
            if not line or line.startswith('#'):
                i += 1
                continue
            
            # Parse COPY instructions
            if line.startswith('COPY'):
                self._extract_copy_paths(line)
            
            # Parse ADD instructions
            elif line.startswith('ADD'):
                self._extract_add_paths(line)
            
            i += 1
    
    def _extract_copy_paths(self, instruction: str):
        """
        Extract source paths from COPY instruction.
        
        Args:
            instruction: COPY instruction line
        """
        # Remove COPY keyword
        instruction = instruction[4:].strip()
        
        # Handle --from= flag for multi-stage builds
        if instruction.startswith('--from='):
            # Extract the stage name/index
            match = re.match(r'--from=(\S+)\s+(.+)', instruction)
            if match:
                instruction = match.group(2)
                # If --from refers to a stage (not external), we skip
                # as those files are already in the builder stage
                return
        
        # Handle --chown flag
        if instruction.startswith('--chown='):
            match = re.match(r'--chown=\S+\s+(.+)', instruction)
            if match:
                instruction = match.group(1)
        
        # Parse source and destination
        # Format: COPY [--options] <src>... <dest>
        parts = instruction.split()
        if len(parts) < 2:
            return
        
        # Last part is destination (inside container), ignore it
        sources = parts[:-1]
        
        # Resolve each source path
        for source in sources:
            self._resolve_path(source)
    
    def _extract_add_paths(self, instruction: str):
        """
        Extract source paths from ADD instruction.
        
        Args:
            instruction: ADD instruction line
        """
        # Similar to COPY, but ADD also supports URLs and tar extraction
        instruction = instruction[3:].strip()
        
        # Handle --chown flag
        if instruction.startswith('--chown='):
            match = re.match(r'--chown=\S+\s+(.+)', instruction)
            if match:
                instruction = match.group(1)
        
        parts = instruction.split()
        if len(parts) < 2:
            return
        
        # Last part is destination
        sources = parts[:-1]
        
        for source in sources:
            # Skip URLs
            if source.startswith(('http://', 'https://')):
                continue
            self._resolve_path(source)
    
    def _resolve_path(self, path_str: str):
        """
        Resolve a path from Dockerfile context and add to files set.
        
        Args:
            path_str: Path string from Dockerfile
        """
        # Remove quotes if present
        path_str = path_str.strip('"\'')
        
        # Resolve relative to repo root (Dockerfile context)
        full_path = self.repo_root / path_str
        
        if full_path.is_file():
            # Add single file
            rel_path = full_path.relative_to(self.repo_root)
            self.files.add(rel_path)
        elif full_path.is_dir():
            # Recursively add all files in directory
            self._add_directory_recursive(full_path)
        else:
            # Path might have wildcards or not exist yet
            # Try glob pattern
            self._add_glob_pattern(path_str)
    
    def _add_directory_recursive(self, directory: Path):
        """
        Recursively add all files in a directory.
        
        Args:
            directory: Directory path
        """
        for item in directory.rglob('*'):
            if item.is_file():
                rel_path = item.relative_to(self.repo_root)
                self.files.add(rel_path)
    
    def _add_glob_pattern(self, pattern: str):
        """
        Add files matching a glob pattern.
        
        Args:
            pattern: Glob pattern string
        """
        for match in self.repo_root.glob(pattern):
            if match.is_file():
                rel_path = match.relative_to(self.repo_root)
                self.files.add(rel_path)
            elif match.is_dir():
                self._add_directory_recursive(match)
