"""The 5 review rules your team agreed (CONTRIBUTING.md), for Dart files. review(text) gives one line per problem:
(rule, line number, the line). review_tests(text) does the same for a test file. Plain Python 3: it reads the code as text."""
import re

RULES = [
    ("R1 every feature file starts with a // comment that says what it does", None),
    ("R2 no print() in app code (the app logs instead)", re.compile(r"^\s*print\(")),
    ("R3 no user text used as a pattern (no RegExp( with it)", re.compile(r"RegExp\(")),
    ("R4 no error text sent to users (no $e in a reply)", re.compile(r"\$e\b|\$\{e\b|e\.toString\(\)")),
    ("R5 every number from the user is checked and capped", None),
]


def review(text):
    lines = text.splitlines(); out = []
    if not text.lstrip().startswith("//"):
        out.append((RULES[0][0], 1, lines[0] if lines else ""))
    for rule, rx in RULES[1:4]:
        for i, l in enumerate(lines, 1):
            if rx.search(l):
                out.append((rule, i, l.strip()))
    reads = [i for i, l in enumerate(lines, 1) if "query['" in l]
    if reads and "int.tryParse(" not in text:
        out.append((RULES[4][0], reads[0], lines[reads[0] - 1].strip()))
    elif reads and not re.search(r"\bmax[A-Z]\w*", text):
        out.append((RULES[4][0], reads[0], "no cap on the numbers"))
    return out


TEST_RULES = [
    ("T1 every test checks something (check(...))", None),
    ("T2 no test that always passes (check(true, ...))", re.compile(r"check\(true\b")),
    ("T3 no sleep in tests (slow and flaky)", re.compile(r"\bsleep\(|Future\.delayed\(")),
    ("T4 no shared app made when the file loads (tests must not depend on each other)", re.compile(r"^final \w+ = fresh\(")),
]


def review_tests(text):
    out = []; lines = text.splitlines()
    heads = list(re.finditer(r"Future<void> (\w+)\(\) async \{", text))
    for k, m in enumerate(heads):
        end = heads[k + 1].start() if k + 1 < len(heads) else len(text)
        nxt = text.find("\n}", m.end()); end = min(end, nxt) if nxt != -1 else end
        if "check(" not in text[m.end():end]:
            out.append((TEST_RULES[0][0], text[:m.start()].count("\n") + 1, "Future<void> " + m.group(1) + "()"))
    for rule, rx in TEST_RULES[1:]:
        for i, l in enumerate(lines, 1):
            if rx.search(l):
                out.append((rule, i, l.strip()))
    return out
