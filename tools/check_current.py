"""Fail closed before interactive MAME launch."""
import sys
from project import current_build

current_build(sys.argv[1], require_package='--source-only' not in sys.argv[2:])
