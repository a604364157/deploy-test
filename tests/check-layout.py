#!/usr/bin/env python3
"""Check module packaging and the six README contracts."""
import re
from pathlib import Path

root = Path(__file__).resolve().parents[1]
root_en = "Overview Usage Examples Requirements Providers Resources Inputs Outputs Notes".split()
example_en = "Overview Usage Requirements Providers Resources Inputs Outputs Example Notes".split()
root_zh = ["概述（Overview）", "用法（Usage）", "示例（Examples）", "版本要求（Requirements）",
           "Providers", "资源（Resources）", "输入（Inputs）", "输出（Outputs）", "其他说明（Notes）"]
example_zh = "概述 用法 依赖要求 Providers 资源 输入 输出 示例 说明".split()
cases = [(root, root_en, root_zh), *((root / "examples" / name, example_en, example_zh)
                                   for name in ("basic", "complete"))]
for directory, en, zh in cases:
    for filename, headings in (("README.md", en), ("README.zh-CN.md", zh)):
        file = directory / filename
        source = file.read_text()
        matches = re.findall(r"^## ([1-9])\. ([^\n]+)$", source, re.M)
        assert matches == [(str(i), title) for i, title in enumerate(headings, 1)], file
        overview = re.split(r"^## [12]\. [^\n]+\n", source, flags=re.M)[1].strip()
        assert "\n\n" not in overview and 0 < len(overview) <= 512, file
        for declaration in ("variable", "output"):
            config = (directory / ("variables.tf" if declaration == "variable" else "outputs.tf")).read_text()
            for name in re.findall(rf'^{declaration} "(\w+)"', config, re.M):
                assert f"| `{name}` |" in source, (file, name)
        print(f"{file.relative_to(root)}: overview {len(overview)} characters")

for name in ("examples/basic", "examples/complete", "tests/lifecycle"):
    main = (root / name / "main.tf").read_text()
    assert re.search(r'^\s*source\s*=\s*"\.\./\.\."$', main, re.M), name
    assert not re.search(r'^\s*version\s*=', main, re.M), name
for path in root.rglob("*.tf"):
    source = path.read_text()
    assert not re.search(r'^(data|import)\s|local-exec|^\s*(access_key|secret_key|session_token)\s*=', source, re.M), path
    if path.name == "versions.tf":
        assert re.search(r'required_version\s*=\s*">= 1.5.7"', source), path
        assert re.search(r'version\s*=\s*"= 0.0.84"', source), path
    for resource_type in re.findall(r'^resource\s+"([^"]+)"', source, re.M):
        assert resource_type == "volcenginecc_vpc_eip", path
for path in root.rglob("*"):
    if ".git" in path.parts or not path.is_file():
        continue
    assert not (".terraform" in path.parts or path.name == ".terraform.lock.hcl"
                or re.search(r'\.tf(state|plan)|\.tfvars(\.json)?$', path.name)
                or path.name.startswith(".env")), path
    if path.suffix in {".tf", ".md", ".yml", ".yaml", ".sh", ".json", ".example", ".py"} and path.name != Path(__file__).name:
        assert not re.search(r'\bAKLT[A-Za-z0-9]{16,}\b', path.read_text()), path
assert all((root / file).is_file() for file in ("LICENSE", "CHANGELOG.md", "docs/real-cloud-validation.md",
                                              ".github/workflows/validate.yml", ".github/workflows/release-check.yml"))
