from pathlib import Path
import re

root = Path(__file__).resolve().parents[1]
for name in ("LICENSE", "CHANGELOG.md", "docs/provider-evidence.md", "docs/real-cloud-validation.md"):
    assert (root / name).is_file(), name
for sub in (".", "examples/basic", "examples/complete", "tests/lifecycle"):
    path = root / sub
    versions = (path / "versions.tf").read_text()
    assert 'required_version = ">= 1.5.7"' in versions
    assert 'version = "= 0.0.196"' in versions
    assert 'source  = "volcengine/volcengine"' in versions
    main = (path / "main.tf").read_text()
    if sub.startswith("examples/"):
        for config in path.glob("*.tf"):
            assert not re.search(r'^\s*module\s+"', config.read_text(), re.M), config
        if sub == "examples/complete":
            assert main == (root / "main.tf").read_text(), "sync complete IAM resources with root"
    elif sub == "tests/lifecycle":
        assert re.search(r'^\s*source\s*=\s*"\.\./\.\."\s*$', main, re.M)
        assert not re.search(r"^\s*version\s*=", main, re.M)
    if sub == "tests/lifecycle":
        continue
    for name in ("README.md", "README.zh-CN.md"):
        file = path / name
        text = file.read_text()
        sections = re.split(r"^## (\d+)\. [^\n]+\n", text, flags=re.M)
        assert sections[1::2] == list("123456789"), file
        overview = sections[2].strip()
        assert "\n\n" not in overview and 0 < len(overview) <= 512, file
        print(f"{file.relative_to(root)} overview: {len(overview)} characters")

for item in root.rglob("*"):
    relative = item.relative_to(root)
    assert not re.search(r"(^|/)(\.terraform(/|$)|\.terraform\.lock\.hcl$)|\.tfstate|\.tfplan", str(relative)), relative
    if item.suffix == ".tf":
        assert not re.search(r'^\s*(?:data|import|backend|provisioner)\s|^\s*(?:access_key|secret_key)\s*=', item.read_text(), re.M), relative

assert not list(root.rglob("*.tfvars"))
