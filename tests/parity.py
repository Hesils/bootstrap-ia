"""Compare les comportements inchangés des ports avec la CLI Node d'origine."""

import argparse
import difflib
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile


ROOT = Path(__file__).resolve().parents[1]
HOOK = r"""
const answers = JSON.parse(process.env.IA_TEST_ANSWERS);
require('readline/promises').createInterface = () => ({
  question: async () => {
    if (!answers.length) throw new Error('Réponse de test manquante');
    return answers.shift();
  },
  close: () => {}
});
require(process.argv[1]);
"""


def run(command, cwd, answers=None, reference=False):
    env = os.environ.copy()
    state = str(Path(cwd) / ".ia-test-state")
    env["XDG_STATE_HOME"] = state
    env["LOCALAPPDATA"] = state
    data = None
    if reference:
        env["IA_TEST_ANSWERS"] = json.dumps(answers or [], ensure_ascii=False)
    elif answers is not None:
        data = ("\n".join(answers) + "\n").encode("utf-8")
    result = subprocess.run(
        command, cwd=cwd, input=data, stdout=subprocess.PIPE,
        stderr=subprocess.PIPE, env=env, timeout=30
    )
    return result.returncode, result.stdout.decode("utf-8", errors="replace"), result.stderr.decode("utf-8", errors="replace")


def fixture(directory):
    directory.mkdir(parents=True)
    (directory / ".git").mkdir()
    (directory / "package.json").write_text(json.dumps({
        "name": "projet-échantillon",
        "type": "module",
        "dependencies": {"react": "^18", "express": "^4"},
        "devDependencies": {"typescript": "^5", "n8n": "1"},
        "scripts": {"test": "echo test", "build": "echo build"},
    }, ensure_ascii=False), encoding="utf-8")
    for name in ("requirements.txt", "Dockerfile", "docker-compose.yml"):
        (directory / name).write_text("", encoding="utf-8")


def output_files(directory):
    paths = []
    for folder in (".context", ".skills"):
        if (directory / folder).exists():
            paths.extend(p for p in (directory / folder).rglob("*") if p.is_file())
    changed = {
        ".context/CLAUDE.md.legacy", ".context/PROJET.md",
        ".context/BACKLOG.md", ".context/PROCESS.md", ".context/PROCESS.md.new",
        ".skills/skill-update/SKILL.md", ".skills/skill-orchestration/SKILL.md",
        ".skills/skill-feasibility/SKILL.md", ".skills/skill-execution/SKILL.md",
        ".skills/skill-qa-audit/SKILL.md", ".skills/skill-memory-dump/SKILL.md",
        ".context/RULES.md", ".skills/skill-migration/SKILL.md", ".skills/skill-rules/SKILL.md",
        ".skills/skill-clarification/SKILL.md",
    }
    return {p.relative_to(directory).as_posix(): p for p in paths
            if p.exists() and p.relative_to(directory).as_posix() not in changed
            and not p.relative_to(directory).as_posix().startswith(".context/RULES/")}


def normalized_metadata(path):
    metadata = json.loads(path.read_text(encoding="utf-8-sig"))
    metadata["files"] = {k.replace("\\", "/"): v for k, v in metadata["files"].items()}
    for key in ("CLAUDE.md", ".github/agents/ia.agent.md", ".context/PROCESS.md",
                ".skills/skill-update/SKILL.md", ".skills/skill-orchestration/SKILL.md",
                ".skills/skill-feasibility/SKILL.md", ".skills/skill-execution/SKILL.md",
                ".skills/skill-qa-audit/SKILL.md", ".skills/skill-memory-dump/SKILL.md",
                ".skills/skill-migration/SKILL.md", ".skills/skill-rules/SKILL.md",
                ".skills/skill-clarification/SKILL.md",
                *(f".github/skills/{name}/SKILL.md" for name in ("concevoir", "coder", "recetter", "retouche", "orchestrer"))):
        metadata["files"].pop(key, None)
    return metadata


def compare(reference, actual, label):
    expected_files = output_files(reference)
    actual_files = output_files(actual)
    if expected_files.keys() != actual_files.keys():
        raise AssertionError(f"{label}: fichiers différents : référence seulement {expected_files.keys() - actual_files.keys()}, port seulement {actual_files.keys() - expected_files.keys()}")
    for name in expected_files:
        if name == ".context/.ia.json":
            expected = normalized_metadata(expected_files[name])
            got = normalized_metadata(actual_files[name])
            if expected != got:
                raise AssertionError(f"{label}: métadonnées différentes\nattendu={expected}\nobtenu={got}")
        else:
            expected = expected_files[name].read_bytes()
            got = actual_files[name].read_bytes()
            if expected != got:
                diff = "".join(difflib.unified_diff(
                    expected.decode("utf-8", errors="replace").splitlines(True),
                    got.decode("utf-8", errors="replace").splitlines(True),
                    fromfile="source/" + name, tofile=label + "/" + name,
                ))
                raise AssertionError(f"{label}: contenu différent pour {name}\n{diff or repr((expected, got))}")


def change_meta(directory):
    path = directory / ".context" / ".ia.json"
    meta = json.loads(path.read_text(encoding="utf-8-sig"))
    key = next(k for k in meta["files"] if k.replace("\\", "/") == ".context/PROCESS.md")
    meta["files"][key]["render"] = "0" * 64
    path.write_text(json.dumps(meta, ensure_ascii=False, indent=2), encoding="utf-8")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--source", required=True, help="clone local de la source Node")
    parser.add_argument("--node", required=True, help="exécutable Node, pour le test seulement")
    parser.add_argument("--bash", help="exécutable Bash")
    parser.add_argument("--powershell", help="exécutable Windows PowerShell ou pwsh")
    args = parser.parse_args()
    if not args.bash and not args.powershell:
        parser.error("fournir --bash et/ou --powershell")
    reference = [args.node, "-e", HOOK, str(Path(args.source).resolve() / "ia.js")]
    ports = {}
    if args.bash:
        ports["bash"] = [args.bash, str(ROOT / "ia")]
    if args.powershell:
        ports["powershell"] = [args.powershell, "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", str(ROOT / "ia.ps1")]

    for action in (["help"], [], ["commande-inconnue"]):
        code, expected, err = run(reference + action, ROOT, reference=True)
        if code:
            raise AssertionError(f"source {action}: code {code}\n{err}")
        for name, command in ports.items():
            code, out, err = run(command + action, ROOT)
            if code or not out.strip():
                raise AssertionError(f"{name} {action}: sortie différente (code {code})\nsource:\n{expected}\nport:\n{out}\nerreurs:\n{err}")

    scenarios = [
        [""] * 16,
        ["PostgreSQL", "VPS Linux", "pytest -q", ".env, migrations/",
         "Une idée métier", "API, formulaire", "BDD, courriel", "API : interface, TVA : taxe",
         "Pas de suppression, contrôles", "Utiliser PostgreSQL", "4", "5",
         'Équipe "Alpha" \\ branche', "Éviter le cache", "Français / English",
         'Aucun push "$HOME" \\ branche'],
        [""] * 16,
    ]

    with tempfile.TemporaryDirectory(prefix="ia-parity-") as tmp:
        root = Path(tmp)
        for scenario, answers in enumerate(scenarios):
            projects = {}
            for name in ["source", *ports]:
                project = root / str(scenario) / name / "projet é [test]"
                fixture(project)
                if scenario == 2:
                    for filename in ("package.json", "requirements.txt", "Dockerfile", "docker-compose.yml"):
                        (project / filename).unlink()
                projects[name] = project
                command = reference if name == "source" else ports[name]
                code, out, err = run(command + ["init"], project, answers, name == "source")
                if code:
                    raise AssertionError(f"{name} init: code {code}\n{out}\n{err}")
                if name == "source" and (err or not (project / "CLAUDE.md").exists()):
                    raise AssertionError(f"source init incomplète\n{out}\n{err}")
            for name in ports:
                compare(projects["source"], projects[name], f"{name} init {scenario}")

            for name in ports:
                migrated = root / str(scenario) / ("migration-" + name) / "projet é [test]"
                shutil.copytree(projects["source"], migrated)
                if name == "powershell":
                    path = migrated / ".context" / ".ia.json"
                    meta = json.loads(path.read_text(encoding="utf-8-sig"))
                    meta["files"] = {k.replace("\\", "/"): v for k, v in meta["files"].items()}
                    path.write_text(json.dumps(meta, ensure_ascii=False, indent=2), encoding="utf-8")
                code, out, err = run(ports[name] + ["update"], migrated)
                if code:
                    raise AssertionError(f"{name} migration: code {code}\n{out}\n{err}")
                compare(projects["source"], migrated, f"{name} migration de métadonnées")

            if "bash" in ports and "powershell" in ports:
                for origin, target in (("bash", "powershell"), ("powershell", "bash")):
                    migrated = root / str(scenario) / (origin + "-vers-" + target) / "projet é [test]"
                    shutil.copytree(projects[origin], migrated)
                    code, out, err = run(ports[target] + ["update"], migrated)
                    if code:
                        raise AssertionError(f"{origin} vers {target}: code {code}\n{out}\n{err}")
                    compare(projects["source"], migrated, f"{origin} vers {target}")

            for name, project in projects.items():
                command = reference if name == "source" else ports[name]
                code, out, err = run(command + ["init"], project, [""] * (15 if name == "source" else 21), name == "source")
                if code:
                    raise AssertionError(f"{name} réinitialisation: code {code}\n{out}\n{err}")
            for name in ports:
                compare(projects["source"], projects[name], f"{name} init sans écrasement")

            for name, project in projects.items():
                command = reference if name == "source" else ports[name]
                code, out, err = run(command + ["init"], project, ["n"] * 14 + ["o", "Español", "Pas de push"] + ([] if name == "source" else ["n"] * 6), name == "source")
                if code:
                    raise AssertionError(f"{name} écrasement sélectif: code {code}\n{out}\n{err}")
            for name in ports:
                compare(projects["source"], projects[name], f"{name} écrasement sélectif")

            def execute_all(arguments):
                for name, project in projects.items():
                    command = reference if name == "source" else ports[name]
                    code, out, err = run(command + arguments, project, reference=name == "source")
                    if code:
                        raise AssertionError(f"{name} {' '.join(arguments)}: code {code}\n{out}\n{err}")
                for name in ports:
                    compare(projects["source"], projects[name], f"{name} {' '.join(arguments)}")

            execute_all(["update"])
            for project in projects.values():
                with (project / ".context" / "PROCESS.md").open("ab") as f:
                    f.write(b"\nPersonnalisation\n")
            execute_all(["update"])
            for project in projects.values():
                change_meta(project)
            execute_all(["update"])
            execute_all(["update"])
            for name, project in projects.items():
                command = reference if name == "source" else ports[name]
                code, out, err = run(command + ["update", "--adopt"], project, reference=name == "source")
                if code == 0:
                    raise AssertionError(f"{name}: adoption acceptée malgré un .new\n{out}\n{err}")
            for name in ports:
                compare(projects["source"], projects[name], f"{name} adoption bloquée")
            for project in projects.values():
                (project / ".context" / "PROCESS.md.new").unlink()
            execute_all(["update", "--adopt"])
            for project in projects.values():
                (project / ".context" / "FEASIBILITY.md").unlink()
                (project / ".context" / "PROJET.md").unlink()
                (project / ".context" / "BACKLOG.md").write_text(
                    "# Backlog\n- [x] terminé\n  détails\n- [ ] actif\n  détails\n## Fini\n",
                    encoding="utf-8",
                )
            execute_all(["update"])
            execute_all(["clean"])
            for project in projects.values():
                (project / ".context" / "BACKLOG.md").write_bytes(
                    b"Titre\r\n- [x] termine\r\n  detail\r\n- [ ] actif\r\n## Suite\r\n"
                )
            execute_all(["clean"])
            print(f"Scénario {scenario + 1} : parité vérifiée ({', '.join(ports)}).")


if __name__ == "__main__":
    main()
