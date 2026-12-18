"""Vérifie les rendus complets et les migrations croisées des deux ports."""

import argparse
import json
import os
import shutil
import subprocess
import uuid
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def command(root, port, args):
    if port == "bash":
        return [args.bash, str(root / "ia")]
    return [args.powershell, "-NoProfile", "-ExecutionPolicy", "Bypass",
            "-File", str(root / "ia.ps1")]


def run(root, port, args, project, action, answers=None):
    env = os.environ.copy()
    state = str(project / ".ia-test-state")
    env["XDG_STATE_HOME"] = state
    env["LOCALAPPDATA"] = state
    result = subprocess.run(command(root, port, args) + [action], cwd=project,
                            input=None if answers is None else ("\n".join(answers) + "\n").encode("utf-8"),
                            stdout=subprocess.PIPE, stderr=subprocess.PIPE, env=env, timeout=180)
    if result.returncode:
        raise AssertionError(f"{port} {action}: {result.stdout.decode('utf-8', 'replace')}\n"
                             f"{result.stderr.decode('utf-8', 'replace')}")


def fixture(project, stack):
    project.mkdir(parents=True)
    if stack:
        (project / "package.json").write_text(json.dumps({
            "name": 'Projet É @@LANGUAGE@@ "$HOME" \\ &',
            "type": "module", "dependencies": {"react": "1", "express": "1"},
            "devDependencies": {"typescript": "1", "n8n": "1"},
            "scripts": {"test": "test", "lint": "lint"},
        }, ensure_ascii=False), encoding="utf-8")
        for name in ("requirements.txt", "Dockerfile", "docker-compose.yml"):
            (project / name).touch()


def capture(project):
    result = {}
    for folder in (".context", ".skills", ".github"):
        for path in (project / folder).rglob("*"):
            if not path.is_file():
                continue
            name = path.relative_to(project).as_posix()
            raw = path.read_bytes()
            if name == ".context/.ia.json":
                meta = json.loads(raw.decode("utf-8"))
                meta["files"] = {k.replace("\\", "/"): v for k, v in meta["files"].items()}
                result[name] = meta
            else:
                result[name] = raw
    return result


def compare(a, b, label):
    for key in sorted(a.keys() | b.keys()):
        if a.get(key) != b.get(key):
            raise AssertionError(f"{label} : différence dans {key}")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--bash", required=True)
    parser.add_argument("--powershell", required=True)
    parser.add_argument("--legacy-root", type=Path,
                        help="copie locale de l'ancienne version, pour tester sa migration")
    args = parser.parse_args()
    if args.legacy_root:
        args.legacy_root = args.legacy_root.resolve()
    work = ROOT / "tests" / ("parity-work-" + uuid.uuid4().hex)
    project = work / "projet é [test]"
    answers = [
        'Base @@STACK@@ $HOME & \\', 'infra é', 'test $(danger)', 'a, b',
        'Concept @@INPUTS@@', 'API &', 'Sortie \\', 'clé, valeur', 'règle $HOME',
        'décision', '4', '5', 'Format @@MAXFILES@@ $HOME & \\', 'piège',
        'Français @@STRICTNESS@@', 'Pas de $HOME & \\ @@LANGUAGE@@',
    ]
    try:
        for stack, values in ((False, [""] * 16), (True, answers)):
            initial = {}
            for port in ("bash", "powershell"):
                if project.exists():
                    shutil.rmtree(project)
                fixture(project, stack)
                run(ROOT, port, args, project, "init", values)
                initial[port] = capture(project)
            compare(initial["bash"], initial["powershell"], f"init stack={stack}")
            if stack:
                assert b'@@INPUTS@@' in initial["bash"][".context/PRODUCT.md"]
                assert b'@@MAXFILES@@ $HOME & \\' in initial["bash"][".context/PROCESS.md"]
                assert b'@@LANGUAGE@@' in initial["bash"][".github/agents/ia.agent.md"]

            proposals = {}
            for origin, target in (("bash", "powershell"), ("powershell", "bash")):
                if project.exists():
                    shutil.rmtree(project)
                fixture(project, stack)
                run(args.legacy_root or ROOT, origin, args, project, "init", values)
                before = capture(project)
                baseline = work / "baseline"
                if baseline.exists():
                    shutil.rmtree(baseline)
                shutil.copytree(project, baseline)
                run(ROOT, target, args, project, "update")
                compare(before, capture(project), f"migration {origin} vers {target}")
                shutil.rmtree(project)
                shutil.copytree(baseline, project)
                path = project / ".context" / "PROCESS.md"
                path.write_bytes(path.read_bytes() + b"\nPersonnalisation\n")
                meta_path = project / ".context" / ".ia.json"
                meta = json.loads(meta_path.read_text(encoding="utf-8"))
                meta["config"]["maxFiles"] = "9"
                meta_path.write_text(json.dumps(meta, ensure_ascii=False, indent=2), encoding="utf-8")
                customized = path.read_bytes()
                run(ROOT, target, args, project, "update")
                assert path.read_bytes() == customized
                new = path.with_name(path.name + ".new")
                assert b"9 fichiers" in new.read_bytes()
                proposed = new.read_bytes()
                proposals[target] = proposed
                run(ROOT, target, args, project, "update")
                assert new.read_bytes() == proposed and path.read_bytes() == customized
            assert proposals["bash"] == proposals["powershell"]
        print("Parité complète et migrations croisées vérifiées.")
    finally:
        if work.exists():
            shutil.rmtree(work)


if __name__ == "__main__":
    main()
