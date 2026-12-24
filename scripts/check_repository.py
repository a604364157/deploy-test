#!/usr/bin/env python3
"""Check package layout, README contracts and accidental credentials."""
import re
import subprocess
from pathlib import Path

root = Path(__file__).resolve().parents[1]
headings = {
    "module-zh": "概述（Overview）|用法（Usage）|示例（Examples）|版本要求（Requirements）|Providers（Providers）|资源（Resources）|输入（Inputs）|输出（Outputs）|其他说明（Notes）",
    "module-en": "Overview|Usage|Examples|Requirements|Providers|Resources|Inputs|Outputs|Notes",
    "example-zh": "概述|用法|依赖要求|Providers|资源|输入|输出|示例|说明",
    "example-en": "Overview|Usage|Requirements|Providers|Resources|Inputs|Outputs|Example|Notes",
}
for rel in (".", "examples/basic", "examples/complete"):
    folder = root / rel
    for suffix, lang in (("README.md", "en"), ("README.zh-CN.md", "zh")):
        path = folder / suffix
        text = path.read_text()
        kind = "module" if rel == "." else "example"
        assert re.findall(r"^## (?:[1-9]\. )(.+)$", text, re.M) == headings[f"{kind}-{lang}"].split("|"), path
        assert re.findall(r"^## ([1-9])\. ", text, re.M) == list("123456789"), path
        overview = re.split(r"^## [12]\. .+\n", text, flags=re.M)[1].strip()
        assert 0 < len(overview) <= 512 and "\n\n" not in overview, path
        print(f"{path.relative_to(root)}: overview {len(overview)} characters")
        if kind == "example":
            for cmd in ("terraform init", "terraform plan", "check-plan", "terraform apply", "# terraform destroy"):
                assert cmd in text, (path, cmd)
            tf = (folder / "main.tf").read_text()
            normalized = re.sub(r" *=", " =", tf)
            assert 'source = "terraform-volcenginecc-modules/idle-access-key-cleanup/volcenginecc"' in normalized, path
            assert 'version = "1.0.0"' in normalized, path
            assert not (folder / "modules").exists(), path
            assert (folder / "scripts/prepare_imports.py").read_bytes() == (root / "scripts/prepare_imports.py").read_bytes()
            assert 'version = "= 0.0.83"' in (folder / "versions.tf").read_text()

for rel in (".", "examples/basic", "examples/complete", "tests/lifecycle"):
    folder = root / rel
    files = sorted(folder.glob("*.tf"))
    assert any('required_version = ">= 1.5.7"' in p.read_text() for p in files), folder
    for p in [*files, *folder.glob("*.example.json")]:
        text = p.read_text()
        assert not re.search(r'(?im)^\s*(?:secret_key|secret_access_key)\s*[=:]\s*"[^"]+"|AK(?:LT|TP)[a-z0-9]{16,}', text), p
        assert not re.search(r"\bS0[12]\b", text), p

assert 'version = ">= 0.0.83"' in (root / "versions.tf").read_text()
for file in ("LICENSE", "CHANGELOG.md", ".gitignore", "SECURITY.md"):
    assert (root / file).stat().st_size > 0
for shell in (*root.glob("scripts/*.sh"), *root.glob("tests/*.sh")):
    subprocess.run(["bash", "-n", str(shell)], check=True)
print("PASS: README, example contract, version pins, Bash syntax and credential scan")
