#!/usr/bin/env python3
"""Fill in the local-package backlink XcodeGen 2.49 omits.

XcodeGen writes XCSwiftPackageProductDependency for a local package with
productName only. xcodebuild can guess the package; Xcode.app reports
"Missing package product" until the dependency points at the
XCLocalSwiftPackageReference. Idempotent.
"""

import re
import sys
from pathlib import Path


def link(text: str) -> str:
    refs = re.findall(
        r"([A-F0-9]{24}) /\* (XCLocalSwiftPackageReference \"[^\"]*\") \*/ = \{",
        text,
    )
    if len(refs) != 1:
        raise SystemExit(f"expected one local Swift package reference, found {len(refs)}")
    ref_id, ref_comment = refs[0]
    backlink = f"\t\t\tpackage = {ref_id} /* {ref_comment} */;\n"

    def replacer(match: re.Match[str]) -> str:
        block = match.group(0)
        if "\n\t\t\tpackage = " in block:
            return block
        return block.replace(
            "\t\t\tisa = XCSwiftPackageProductDependency;\n",
            "\t\t\tisa = XCSwiftPackageProductDependency;\n" + backlink,
            1,
        )

    updated, count = re.subn(
        r"\t\t[A-F0-9]{24} /\* [^*]+ \*/ = \{\n"
        r"\t\t\tisa = XCSwiftPackageProductDependency;\n"
        r"(?:\t\t\tpackage = [^\n]*;\n)?"
        r"\t\t\tproductName = [^\n]*;\n"
        r"\t\t\};",
        replacer,
        text,
    )
    if count < 1:
        raise SystemExit("no XCSwiftPackageProductDependency blocks found")
    return updated


def main() -> None:
    if len(sys.argv) != 2:
        raise SystemExit(f"usage: {sys.argv[0]} path/to/project.pbxproj")
    path = Path(sys.argv[1])
    original = path.read_text()
    updated = link(original)
    if updated != original:
        path.write_text(updated)


if __name__ == "__main__":
    main()
