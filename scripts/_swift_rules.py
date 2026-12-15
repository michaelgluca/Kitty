#!/usr/bin/env python3
"""Checks on Swift source that a line-based grep gets wrong.

Reads file paths from the command line and prints `path:line: rule: source` for each
violation, exiting 1 if there were any. Used by guard-safety-rules.sh.

Comments and the contents of string literals are removed before the code rules run,
so "Call now!" in a string and `x!` in a comment are not reported, and the string
rules see only string literals, so a comment warning against telprompt is not one.
This is a scanner, not a parser: it follows // and /* */ comments, "..." and
\"\"\"...\"\"\" strings and \\(...) interpolation, which is all these rules need.
"""
import re
import sys

# An identifier, a closing bracket or `?` followed directly by `!` is a force unwrap
# (or an implicitly unwrapped type, which is the same hazard). A prefix `!` always
# follows a space, an opening bracket or an operator, so `!flag` and `a != b` do not
# match.
FORCE_UNWRAP = re.compile(r"[A-Za-z0-9_\)\]\}>?]!(?!=)")
FORCE_KEYWORD = re.compile(r"\b(try|as)!")
TRAP = re.compile(r"\b(fatalError|preconditionFailure|unsafelyUnwrapped|unsafeBitCast)\b")

# A string literal that is, or begins, a dialling URL. The only permitted shape is
# the scheme followed at once by an interpolated number: "tel:\(dialable)".
DIAL_LITERAL = re.compile(r"^\s*(telprompt|tel|sms)\s*(:|/|$|\d)", re.I)
DIAL_ALLOWED = re.compile(r"^(tel|sms):\\\([^\"]*\)$")
EMERGENCY_DIGITS = re.compile(r"^\s*((sms|tel)\s*:?\s*(//)?)?\s*(18000|999|112|99|9)\s*$", re.I)

# Files whose whole content is compiled only into Debug builds.
DEBUG_ONLY = {"App/Kitty/UITestSupport.swift"}


def split(source):
    """Yields (line_number, code_without_strings_or_comments, [string_literals])."""
    line, code, strings = 1, [], []
    i, n = 0, len(source)
    block_depth = 0
    while i < n:
        ch = source[i]
        if block_depth:
            if source.startswith("/*", i):
                block_depth += 1; i += 2
            elif source.startswith("*/", i):
                block_depth -= 1; i += 2
            else:
                if ch == "\n":
                    yield line, "".join(code), strings
                    line, code, strings = line + 1, [], []
                i += 1
            continue
        if source.startswith("//", i):
            while i < n and source[i] != "\n":
                i += 1
            continue
        if source.startswith("/*", i):
            block_depth = 1; i += 2
            continue
        if ch == '"':
            triple = source.startswith('"""', i)
            end = '"""' if triple else '"'
            i += len(end)
            literal, depth = [], 0
            while i < n:
                if source[i] == "\\" and i + 1 < n:
                    if source[i + 1] == "(":
                        depth += 1
                    literal.append(source[i:i + 2]); i += 2
                    continue
                if depth:
                    if source[i] == "(":
                        depth += 1
                    elif source[i] == ")":
                        depth -= 1
                    literal.append(source[i]); i += 1
                    continue
                if source.startswith(end, i):
                    i += len(end)
                    break
                if source[i] == "\n":
                    if not triple:
                        break
                    strings.append("".join(literal)); literal = []
                    yield line, "".join(code), strings
                    line, code, strings = line + 1, [], []
                    i += 1
                    continue
                literal.append(source[i]); i += 1
            strings.append("".join(literal))
            code.append('""')
            continue
        if ch == "\n":
            yield line, "".join(code), strings
            line, code, strings = line + 1, [], []
            i += 1
            continue
        code.append(ch); i += 1
    if code or strings:
        yield line, "".join(code), strings


def check(path):
    try:
        source = open(path, encoding="utf-8").read()
    except OSError as error:
        return [f"{path}: could not be read, so it was not checked: {error}"]
    raw = source.split("\n")
    found = []
    for number, code, strings in split(source):
        shown = raw[number - 1].strip() if number <= len(raw) else ""
        def report(rule):
            found.append(f"{path}:{number}: {rule}: {shown}")
        if FORCE_KEYWORD.search(code) or FORCE_UNWRAP.search(code):
            report("force unwrap, force try or force cast")
        if TRAP.search(code) and path not in DEBUG_ONLY:
            report("a call that crashes the app on purpose")
        # A dialling scheme joined to something with + is a URL built in pieces.
        if re.search(r'""\s*\+|\+\s*""', code):
            for literal in strings:
                if DIAL_LITERAL.search(literal) or EMERGENCY_DIGITS.search(literal):
                    report("a dialling URL or number assembled from pieces")
                    break
        for literal in strings:
            if DIAL_LITERAL.search(literal) and not DIAL_ALLOWED.match(literal):
                report('a dialling URL that is not "tel:\\(number)" or "sms:\\(number)"')
                break
    return found


def main():
    problems = []
    for path in sys.argv[1:]:
        problems.extend(check(path))
    for problem in problems:
        print(problem)
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
