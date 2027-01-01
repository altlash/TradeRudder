#!/usr/bin/env python3
# .claude/hooks/lib/junit-failures.py [--all] <root_dir> <marker_file>
# Prints one "ClassName#testName" line per failed/errored test case, from JUnit XML
# reports (Maven Surefire/Failsafe, Gradle) under <root_dir> written AFTER <marker_file> —
# so reports left over from earlier runs are never counted.
# --all: print every executed case instead, as "pass<TAB>Class#test" / "fail<TAB>Class#test"
#        (skipped cases are left out). Used by Test on Edit Hook - Java.
import glob, os, sys
import xml.etree.ElementTree as ET

args = sys.argv[1:]
show_all = bool(args) and args[0] == "--all"
if show_all:
    args = args[1:]
root, marker = args[0], args[1]
since = os.path.getmtime(marker)
patterns = ["**/target/surefire-reports/TEST-*.xml",
            "**/target/failsafe-reports/TEST-*.xml",
            "**/build/test-results/**/*.xml"]
seen = set()
for pattern in patterns:
    for path in glob.glob(os.path.join(root, pattern), recursive=True):
        if "/node_modules/" in path or os.path.getmtime(path) < since:
            continue
        try:
            tree = ET.parse(path)
        except ET.ParseError:
            continue
        for case in tree.iter("testcase"):
            key = f"{case.get('classname', '?')}#{case.get('name', '?')}"
            if key in seen:
                continue
            failed = case.find("failure") is not None or case.find("error") is not None
            if show_all:
                if case.find("skipped") is not None:
                    continue
                seen.add(key)
                print(("fail" if failed else "pass") + "\t" + key)
            elif failed:
                seen.add(key)
                print(key)
