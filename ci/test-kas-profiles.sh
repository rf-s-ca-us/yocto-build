#!/bin/sh
# 校验全部 kas/*.yml 结构、40 位固定 commit SHA、无浮动分支、
# 以及 base/meetup 不引 meta-hermes、daily 引 meta-hermes。
# 若宿主机装有 kas,同时执行 kas dump 验证三套 profile 合并结果。
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
cd "$ROOT"

python3 - <<'PY'
import pathlib, re, sys

root = pathlib.Path(".")
files = sorted((root / "kas").rglob("*.yml"))
assert files, "未找到任何 kas/*.yml"

try:
    import yaml
    have_yaml = True
except ImportError:
    have_yaml = False

print(f"== kas YAML 静态校验 ({len(files)} 个文件, PyYAML={'yes' if have_yaml else 'no'})")

def load_includes(p):
    txt = p.read_text(encoding="utf-8")
    if have_yaml:
        data = yaml.safe_load(txt)
        assert isinstance(data, dict) and data.get("header", {}).get("version") == 14, f"{p}: 缺少 header.version: 14"
        assert "includes" not in data, f"{p}: includes 必须写在 header: 下,不得写在顶层"
        return data, data["header"].get("includes", []) or []
    assert "version: 14" in txt, f"{p}: 缺少 version: 14"
    assert not re.search(r"^includes:\s*$", txt, re.M), f"{p}: includes 必须写在 header: 下"
    inc = re.findall(r"^\s*-\s+([^\s#]+\.yml)\s*$", txt, re.M)
    return txt, inc

def collect_repos(p, seen=None):
    seen = set() if seen is None else seen
    rp = p.resolve()
    if rp in seen:
        return {}
    seen.add(rp)
    data, inc = load_includes(p)
    repos = {}
    if have_yaml:
        for k, v in (data.get("repos") or {}).items():
            repos[k] = v or {}
    else:
        in_repos = False
        cur = None
        for line in data.splitlines():
            if re.match(r"^repos:\s*$", line):
                in_repos = True
                continue
            if in_repos and line and not line.startswith(" "):
                in_repos = False
                cur = None
            if in_repos:
                m = re.match(r"^  ([A-Za-z0-9_.-]+):\s*$", line)
                if m:
                    cur = m.group(1)
                    repos.setdefault(cur, {})
                elif cur:
                    m2 = re.match(r'^    (url|commit|branch|tag):\s*"?([^"#]+?)"?\s*$', line)
                    if m2:
                        repos[cur][m2.group(1)] = m2.group(2)
    for rel in inc:
        repos.update(collect_repos(root / rel, seen))
    return repos

for f in files:
    load_includes(f)
    txt = f.read_text(encoding="utf-8")
    assert "DISTRO_FEATURES" not in txt, f"{f}: 禁止在 kas YAML 中修改 DISTRO_FEATURES"

for name in ("base", "daily", "meetup"):
    pf = root / "kas" / "profiles" / f"{name}.yml"
    assert pf.is_file(), f"缺少 profile: {pf}"
    repos = collect_repos(pf)
    for rname, rcfg in repos.items():
        if "url" in rcfg:
            c = rcfg.get("commit", "")
            assert re.fullmatch(r"[0-9a-f]{40}", c), f"{pf}: repo {rname} 必须锁定 40 位 commit SHA, 实为 {c!r}"
            assert "branch" not in rcfg, f"{pf}: repo {rname} 禁止使用浮动 branch"
    if name in ("base", "meetup"):
        assert "meta-hermes" not in repos, f"{pf}: {name} 不得拉取 meta-hermes"
        print(f"  ok   {name}: 不含 meta-hermes, {sum(1 for v in repos.values() if 'url' in v)} 个外部仓均锁 40 位 SHA")
    else:
        assert "meta-hermes" in repos, f"{pf}: daily 必须拉取 meta-hermes"
        print(f"  ok   {name}: 含 meta-hermes ({repos['meta-hermes']['commit'][:8]}), {sum(1 for v in repos.values() if 'url' in v)} 个外部仓均锁 40 位 SHA")
PY

echo "== kas bblayers 路径规范化回归校验"
grep -q 'normalize-kas-bblayers.py' "$ROOT/setup.sh" || {
	echo "  FAIL setup.sh 未调用 ci/normalize-kas-bblayers.py"
	exit 1
}
grep -q 'normalize-kas-bblayers.py' "$ROOT/.github/workflows/build.yml" || {
	echo "  FAIL .github/workflows/build.yml 未调用 ci/normalize-kas-bblayers.py"
	exit 1
}
python3 - "$ROOT" <<'PY'
import os, pathlib, subprocess, tempfile

root = pathlib.Path(os.sys.argv[1])
script = root / "ci" / "normalize-kas-bblayers.py"
assert os.access(script, os.X_OK), f"{script} 缺少可执行权限"

with tempfile.TemporaryDirectory() as td:
    work = pathlib.Path(td) / "repo"
    build = work / "build"
    conf = build / "conf"
    conf.mkdir(parents=True)
    bblayers = conf / "bblayers.conf"
    bblayers.write_text(
        'BBLAYERS ?= " \\\n'
        '    ${TOPDIR}/../layers/poky/meta \\\n'
        '    ${TOPDIR}/../layers/meta-lubancat-bsp"\n'
        'BBPATH ?= "${TOPDIR}"\n'
        'BBFILES ??= ""\n',
        encoding="utf-8",
    )
    subprocess.run([str(script), str(bblayers), str(build)], check=True)
    out = bblayers.read_text(encoding="utf-8")
    want_poky = os.path.normpath(str(build / ".." / "layers" / "poky" / "meta"))
    want_bsp = os.path.normpath(str(build / ".." / "layers" / "meta-lubancat-bsp"))
    assert want_poky in out, f"缺少规范化 poky 路径 {want_poky}:\n{out}"
    assert want_bsp in out, f"缺少规范化 bsp 路径 {want_bsp}:\n{out}"
    assert ".." not in out, f"规范化结果仍含 '..':\n{out}"
    assert 'BBPATH ?= "${TOPDIR}"' in out, f"BBPATH 未原样保留:\n{out}"
    print("  ok   normalize-kas-bblayers.py 规范化并保留 BBPATH")
PY

if command -v kas >/dev/null 2>&1; then
	echo "== kas dump 合并验证"
	for name in base daily meetup; do
		out=$(kas dump --skip repo_setup_loop --skip repos_checkout --skip repos_apply_patches "kas/profiles/${name}.yml")
		case "$name" in
		base | meetup)
			if printf '%s\n' "$out" | grep -q 'meta-hermes'; then
				echo "  FAIL kas dump $name 意外含 meta-hermes"
				exit 1
			fi
			;;
		daily)
			if ! printf '%s\n' "$out" | grep -q 'meta-hermes'; then
				echo "  FAIL kas dump daily 缺少 meta-hermes"
				exit 1
			fi
			;;
		esac
		echo "  ok   kas dump kas/profiles/${name}.yml"
	done
else
	echo "  skip kas dump (当前环境未安装 kas, 将在 CI gate 中强制执行)"
fi
echo "ok"
