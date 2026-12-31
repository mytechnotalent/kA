#!/usr/bin/env python3
# MIT License
#
# Copyright (c) 2026 Kevin Thomas
#
# Permission is hereby granted, free of charge, to any person obtaining a copy
# of this software and associated documentation files (the "Software"), to deal
# in the Software without restriction, including without limitation the rights
# to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
# copies of the Software, and to permit persons to whom the Software is
# furnished to do so, subject to the following conditions:
#
# The above copyright notice and this permission notice shall be included in all
# copies or substantial portions of the Software.
#
# THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
# IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
# FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
# AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
# LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
# OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
# SOFTWARE.
#
# Author:  Kevin Thomas
# Email:   kevin@mytechnotalent.com
# GitHub:  https://github.com/mytechnotalent
# File:    check_standard.py
# Desc:    Check every source file against the strict Kevin Thomas standard.
# Created: 2026
"""Check ARM64 assembler against the Kevin Thomas standard.

Run it on the engine folder. Every ``.s`` file in ``src`` must have the
header block, a comment in column 55 on every line of code (labels have
none), and a ``@brief @details @param @retval`` block above every global
function, followed by a ``.Function_Step`` label. Python files need the MIT
header, docstrings, full type annotations and functions of at most eight
lines. Scripts need the header with FILE, DESCRIPTION and BRIEF, and a
comment above every section. With ``--fix`` the assembler is lined up first.

    python3 tools/check_standard.py --fix
"""

from __future__ import annotations

import ast
import re
import sys
from collections.abc import Iterator
from pathlib import Path

#: Folder of the project.
ROOT: Path = Path(__file__).resolve().parent.parent
#: Most lines that the body of a Python function may have.
MAX_BODY: int = 8
#: Fields of the header of a script, in their order.
SCRIPT_FIELDS: tuple[str, ...] = ("# ====", "# FILE:", "# DESCRIPTION:", "# BRIEF:", "# AUTHOR: Kevin Thomas",
                                  "# CREATION DATE:", "# UPDATE DATE:")
#: The column, counting from one, where every comment starts.
COLUMN: int = 55
#: How far a mnemonic is padded before its operands.
MNEMONIC: int = 8
#: Directives that stand at the left edge.
LEFT: tuple[str, ...] = (".include", ".section", ".text", ".const", ".cstring", ".global", ".equ", ".zerofill", ".p2align", ".macro")
#: The words every header block holds.
HEADER: tuple[str, ...] = ("FILE:", "DESCRIPTION:", "AUTHOR: Kevin Thomas", "CREATION DATE:", "UPDATE DATE:")
#: The tags every function block holds.
TAGS: tuple[str, ...] = ("@brief", "@details", "@param", "@retval")
#: Code, then an optional comment; slashes inside a string are code.
SPLIT: re.Pattern[str] = re.compile(r'^((?:"(?:\\.|[^"\\])*"|[^"/]|/(?!/))*)(?://\s*(.*))?$')


def place(code: str) -> str:
    """Put one piece of code at its indentation.

    Args:
        code: A label, directive or instruction without its comment.

    Returns:
        The code indented and with operands lined up.
    """
    if code.endswith(":") or code.startswith(LEFT):
        return code
    word, _, rest = code.partition(" ")
    return f"  {word.ljust(MNEMONIC - 1)} {rest.strip()}".rstrip()


def line_up(line: str) -> str:
    """Line up one line that is outside every block comment.

    Args:
        line: The line as written.

    Returns:
        The line with its comment in the right column.
    """
    match = SPLIT.match(line.strip())
    code, comment = match.group(1).strip(), match.group(2)
    if not code:
        return line.rstrip()
    if comment is None:
        return place(code)
    return f"{place(code).ljust(COLUMN - 1)}// {comment}"


def walk(lines: list[str]) -> list[tuple[str, bool]]:
    """Mark every line as inside a block comment or not.

    Args:
        lines: The lines of one file.

    Returns:
        Each line with a flag that is true for block comment lines.
    """
    out, inside = [], False
    for line in lines:
        inside = inside or line.lstrip().startswith("/*")
        out.append((line, inside))
        inside = inside and "*/" not in line
    return out


def formatted(text: str) -> str:
    """Line up a whole file.

    Args:
        text: The file as written.

    Returns:
        The file as it should be.
    """
    rows = [line if block else line_up(line) for line, block in walk(text.split("\n"))]
    return "\n".join(rows)


def line_fault(line: str) -> str:
    """Name what is wrong with one line of code, if anything.

    Args:
        line: A line outside every block comment, already lined up.

    Returns:
        The fault, or an empty string.
    """
    code = SPLIT.match(line.strip()).group(1).strip()
    if not code or code.endswith(":"):
        return "label must stand alone" if code and "//" in line else ""
    if line.find("//", COLUMN - 1) != COLUMN - 1:
        return f"no comment in column {COLUMN}"
    return ""


def function_fault(text: str, name: str) -> str:
    """Name what is wrong with one global function, if anything.

    Args:
        text: The whole file.
        name: The symbol after ``.global``.

    Returns:
        The fault, or an empty string.
    """
    before = text.split(f".global {name} ")[0]
    block = before[before.rfind("/**") :]
    if not all(tag in block for tag in TAGS) or block.count("*/") != 1:
        return f"{name} has no full doc block"
    return "" if f"\n.{name[1:]}_" in text else f"{name} has no .{name[1:]}_Step label"


def check_file(path: Path) -> list[str]:
    """Collect every standard violation in one file.

    Args:
        path: The ``.s`` file.

    Returns:
        One message per violation; empty if the file is clean.
    """
    text = path.read_text()
    bad = [f"{path}: header lacks {word}" for word in HEADER if word not in text[:600]]
    for number, (line, block) in enumerate(walk(text.split("\n")), 1):
        fault = "" if block else line_fault(line)
        bad += [f"{path}:{number}: {fault}"] if fault else []
    names = re.findall(r"^\.global (_\w+) ", text, re.MULTILINE)
    return bad + [f"{path}: {f}" for f in (function_fault(text, n) for n in names) if f]


def body_lines(node: ast.FunctionDef) -> int:
    """Count the lines of a function body without its docstring.

    Args:
        node: The function.

    Returns:
        Number of lines from the first statement to the last.
    """
    body = node.body[1:] if ast.get_docstring(node) else node.body
    return body[-1].end_lineno - body[0].lineno + 1 if body else 0


def annotated(node: ast.FunctionDef) -> bool:
    """Test whether a function states every type.

    Args:
        node: The function.

    Returns:
        True if the result and every argument are annotated.
    """
    return node.returns is not None and all(a.annotation for a in node.args.args if a.arg not in ("self", "cls"))


def check_function(node: ast.FunctionDef) -> Iterator[str]:
    """Check one Python function.

    Args:
        node: The function.

    Yields:
        One message for each fault.
    """
    if body_lines(node) > MAX_BODY:
        yield f"{node.lineno}: {node.name} has {body_lines(node)} lines, limit is {MAX_BODY}"
    if not ast.get_docstring(node):
        yield f"{node.lineno}: {node.name} has no docstring"
    if not annotated(node):
        yield f"{node.lineno}: {node.name} is not fully annotated"


def check_python(path: Path) -> list[str]:
    """Check one Python file.

    Args:
        path: The ``.py`` file.

    Returns:
        One message per violation; empty if the file is clean.
    """
    tree = ast.parse(text := path.read_text())
    bad = [] if "# MIT License" in text and ast.get_docstring(tree) else ["1: needs the MIT header and a module docstring"]
    bad += [f for n in ast.walk(tree) if isinstance(n, ast.FunctionDef) for f in check_function(n)]
    return [f"{path.name}:{fault}" for fault in bad]


def check_script(path: Path) -> list[str]:
    """Check one shell script.

    Args:
        path: The ``.sh`` file.

    Returns:
        One message per violation; empty if the file is clean.
    """
    header, *sections = path.read_text().removeprefix("#!/bin/bash\n").rstrip().split("\n\n")
    places = [header.find(field) for field in SCRIPT_FIELDS]
    ordered = places[0] == 0 and -1 not in places and places == sorted(places)
    bad = [] if ordered else [f"{path.name}: header does not follow the standard"]
    return bad + [f"{path.name}: no comment above: {s.splitlines()[0]}" for s in sections if not s.startswith("# ")]


def fix_columns(paths: list[Path]) -> None:
    """Line up every assembler file.

    Args:
        paths: The ``.s`` files.

    Returns:
        None.
    """
    for path in paths:
        path.write_text(formatted(path.read_text()))


def faults(asm: list[Path], python: list[Path], scripts: list[Path]) -> list[str]:
    """Check every file with the rules of its language.

    Args:
        asm: Assembler files.
        python: Python files.
        scripts: Shell scripts.

    Returns:
        All messages.
    """
    bad = [f for p in asm for f in check_file(p)] + [f for p in python for f in check_python(p)]
    return bad + [f for p in scripts for f in check_script(p)]


def main() -> int:
    """Check, and with ``--fix`` line up, the whole project.

    Returns:
        Zero if every file is clean, one otherwise.
    """
    asm, python, scripts = (sorted(ROOT.glob(g)) for g in ("src/*.s", "tools/*.py", "*.sh"))
    if "--fix" in sys.argv:
        fix_columns(asm)
    bad = faults(asm, python, scripts)
    print("\n".join(bad) or f"Standard: {len(asm) + len(python) + len(scripts)} files, no faults")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
