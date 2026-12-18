#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
IA=$ROOT/ia
WORK="$ROOT/tests/linux-work-$$"
mkdir "$WORK"
trap 'rm -rf -- "$WORK"' EXIT
export XDG_STATE_HOME="$WORK/state"
mkdir -p "$WORK/project"
cd "$WORK/project"
"$IA" help > "$WORK/help"
cmp "$ROOT/templates/help.txt" "$WORK/help"
"$IA" > "$WORK/usage"
"$IA" commande-inconnue > "$WORK/usage-unknown"
cmp "$WORK/usage" "$WORK/usage-unknown"

cat > package.json <<'JSON'
{
  "name": "équipe-\uD83D\uDE80-\"A\"",
  "type": "module",
  "dependencies": {"react": "^19", "express": "4", "n8n": "0"},
  "devDependencies": {"typescript": "5", "express": null},
  "scripts": {"test": "echo x", "lint:é": "echo y"},
  "other": {"text": "a \"name\": \"decoy\""}
}
JSON
touch requirements.txt Dockerfile docker-compose.yml
printf '%s\n' 'PostgreSQL' 'hébergement à Paris' 'make test' '.env, données/' \
  'Pitch café' 'API' 'Emails' 'SKU : référence, État : statut' 'règle 1, règle 2' \
  'Choix stratégique' '5' '4' 'Git maison' 'éviter la perte' 'Français & anglais' \
  'pas de push' | "$IA" init > "$WORK/init.log"
agent=.github/agents/ia.agent.md
[[ -f $agent && ! -e CLAUDE.md ]]
grep -Fxq 'name: ia' "$agent"
grep -Fq 'équipe-🚀-"A"' "$agent"
grep -Fq 'Node.js (module)' .context/ARCHITECTURE.md
grep -Fq -- '- TypeScript' .context/ARCHITECTURE.md
grep -Fq -- '- React' .context/ARCHITECTURE.md
grep -Fq -- '- n8n' .context/ARCHITECTURE.md
! grep -Fq -- '- Express' .context/ARCHITECTURE.md
grep -Fq -- '- `npm run lint:é`' .context/ARCHITECTURE.md
grep -Fq 'hébergement à Paris' .context/ARCHITECTURE.md
grep -Fq 'Respecter le format : Git maison.' .context/PROCESS.md
grep -Fq '4 fichiers modifiés max par ticket, hors `.context/`' .context/PROCESS.md
for rule in 'sous-dossiers inclus' 'quelle que soit' 'STOP immédiat' 'ni `.skills/` ni `.github/`' 'protection, de validation et de contrôle avant commit'; do
  grep -Fq "$rule" .context/PROCESS.md
done
for rule in 'tranches verticales' 'résultats observables' 'échouer car le comportement est absent' 'vert avant de passer à la tranche suivante' 'ne vérifient pas les détails internes'; do
  grep -Fq "$rule" .context/PROCESS.md
done
for rule in 'Si le ticket validé définit déjà le travail, ne pas redemander une confirmation des seams' 'implémenter le minimum nécessaire' 'rétablir un signal fiable avant de poursuivre'; do
  grep -Fq "$rule" .skills/skill-execution/SKILL.md
done
for name in feasibility execution qa-audit orchestration; do
  grep -Fq 'uniquement les fichiers hors `.context/`' ".skills/skill-$name/SKILL.md"
done
grep -Fq 'répéter les contrôles du point 4' .skills/skill-qa-audit/SKILL.md
grep -Fq "l'attribution au ticket sont vérifiés séparément" .skills/skill-qa-audit/SKILL.md
for rule in 'deux rubriques distinctes intitulées **Spécification** et **Standards**' 'sans rejouer ni recopier les validations' "Un code smell, une heuristique ou une préférence n'est jamais un KO à lui seul" "un KO doit s'appuyer sur une exigence explicite non respectée ou un défaut observable" 'Dans chaque rubrique sans constat, écrire « aucun écart identifié »' "appliquer le contrôle d'accord du point 4"; do
  grep -Fq "$rule" .skills/skill-qa-audit/SKILL.md
done
grep -Fq "Cette exclusion n'élargit pas les permissions" .skills/skill-memory-dump/SKILL.md
grep -Fq 'Au bout de 5 itérations' .context/FEASIBILITY.md
grep -Fq 'Français & anglais. Concision' "$agent"
grep -Fq 'éviter la perte' .context/RULES/general.md
grep -Fq '[general.md](general.md)' .context/RULES/INDEX.md
[[ ! -e .context/RULES.md ]]
cmp .skills/skill-rules/SKILL.md "$ROOT/templates/skill-rules.md"
for rule in 'Tant que `.context/RULES.md` existe' 'environ 100 lignes' 'ne le supprime que sur ordre exprès' 'avant une écriture de règles'; do
  grep -Fq "$rule" .skills/skill-rules/SKILL.md
done
clarification=.skills/skill-clarification/SKILL.md
cmp "$clarification" "$ROOT/templates/skill-clarification.md"
for rule in 'quel que soit le cas' 'une décision à la fois' 'dans le chat' 'Contexte fonctionnel' 'Conséquences concrètes' 'Options et implications' 'Après la réponse'; do
  grep -Fq "$rule" "$clarification"
done
grep -Fq '.skills/skill-clarification/SKILL.md' "$agent"
names=(concevoir coder recetter retouche)
for n in 1 2 3 4; do
  name=${names[n-1]}
  skill=".github/skills/$name/SKILL.md"
  grep -Fxq "name: $name" "$skill"
  grep -Fq "son Cas $n" "$skill"
  grep -Fq '.github/agents/ia.agent.md' "$skill"
  grep -Fq "demande accompagnant l'invocation" "$skill"
  ! grep -Fq '$ARGUMENTS' "$skill"
  cmp "$skill" "$ROOT/templates/$name.md"
done
grep -Fq 'condition de bascule vers le Cas 1' .github/skills/retouche/SKILL.md
orchestration=.skills/skill-orchestration/SKILL.md
cmp "$orchestration" "$ROOT/templates/skill-orchestration.md"
for rule in 'sans inclure les tickets préexistants' 'une validation seule' 'Cas 2 puis Cas 3' 'sous-agent indisponible' 'leurs commits normaux de clôture' 'sans redemander une approbation par ticket' 'sans exiger que le ticket purgé soit encore dans le backlog' 'diff indexé juste avant le commit' "aucune règle projet n'exige une validation supplémentaire" "état d'une exécution antérieure" 'aucun autre ticket coché' 'résultat incertain' 'outil `ask_user`' 'liste multisélection' 'hors Cas 1, aucun ticket' 'présélectionne uniquement' 'tous les autres étant décochés' 'Si la sélection est vide' "état ouvert/fermé est ambigu" 'unique dans tout le backlog' "liste ordonnée exacte des seuls ID sélectionnés" 'sélection seule' 'une liste complète ne sont pas disponibles'; do
  grep -Fiq "$rule" "$orchestration"
done
! grep -Fiq 'approbation explicite distincte' "$orchestration"
grep -Fq 'En mode manuel, proposer le commit' .context/PROCESS.md
grep -Fq 'En orchestration acceptée, rendre les preuves' .skills/skill-qa-audit/SKILL.md
grep -Fq 'ne lance rien avant confirmation explicite' "$agent"
dump=.skills/skill-memory-dump/SKILL.md
cmp "$dump" "$ROOT/templates/skill-memory-dump.md"
for rule in 'établie, durable et réutilisable' 'sans chercher de sources externes' 'résultats incertains' 'Ne duplique' 'donnée sensible' 'zones protégées' 'aucune connaissance pertinente nouvelle' 'rien à conserver' 'ne modifie rien' 'ne prétends pas avoir réussi' 'sans demander de consentement supplémentaire' 'Cas 0.2 explicite' 'sans relancer cette méthode'; do
  grep -Fq "$rule" "$dump"
done
for rule in 'Avant toute proposition de `/clear`' 'exécute son mode automatique' 'ne définit pas de mode automatique compatible' 'si son `.new` attend une fusion' 'pour le Cas 0.2 lui-même' "avant de proposer explicitement l'orchestration" 'sans demander de `/clear` pendant le cycle'; do
  grep -Fq "$rule" "$agent"
done
for rule in 'chaque sous-agent Cas 2 ou Cas 3' 'sur son propre contexte' 'avant la proposition de commit' 'séparation est incertaine' 'changements éventuels survenus après un commit' "ni à celui d'un autre ticket"; do
  grep -Fq "$rule" "$orchestration"
done
grep -Fq 'En orchestration, retourner au coordinateur sans demander de `/clear`' .skills/skill-qa-audit/SKILL.md
grep -Fq 'sans second `Edit` du backlog' .skills/skill-feasibility/SKILL.md
wrapper=.github/skills/orchestrer/SKILL.md
cmp "$wrapper" "$ROOT/templates/orchestrer.md"
grep -Fxq 'name: orchestrer' "$wrapper"
grep -Fq ".skills/skill-orchestration/SKILL.md" "$wrapper"
grep -Fq "L'invocation seule ne valide aucun ticket" "$wrapper"
[[ ! -e .context/ORCHESTRATION.md ]]
for n in 1 2 3 4; do [[ ! -e ".github/skills/cas-$n" ]]; done

source "$ROOT/linux/json.sh"
json_read .context/.ia.json
j_get "$J_ROOT" projectName; [[ ${J_VAL[REPLY]} == 'équipe-🚀-"A"' ]]
j_get "$J_ROOT" files; files=$REPLY
j_get "$files" '.context/PROCESS.md'; entry=$REPLY
j_get "$entry" file; expected=${J_VAL[REPLY]}
[[ $(sha256sum .context/PROCESS.md | cut -d' ' -f1) == "$expected" ]]
j_get "$files" "$orchestration"; entry=$REPLY
((entry != 0))
j_get "$entry" file; expected=${J_VAL[REPLY]}
[[ $(sha256sum "$orchestration" | cut -d' ' -f1) == "$expected" ]]
j_get "$files" "$wrapper"; entry=$REPLY
((entry != 0))
j_get "$entry" file; expected=${J_VAL[REPLY]}
[[ $(sha256sum "$wrapper" | cut -d' ' -f1) == "$expected" ]]
"$IA" update > "$WORK/update.log"
grep -Fq '= .context/PROCESS.md à jour.' "$WORK/update.log"
grep -Fq 'éviter la perte' .context/RULES/general.md
grep -Fq '[general.md](general.md)' .context/RULES/INDEX.md
mkdir -p "$WORK/legacy-rules/.context"
printf 'Règle ancienne à préserver\n' > "$WORK/legacy-rules/.context/RULES.md"
(cd "$WORK/legacy-rules" && "$IA" update > "$WORK/legacy-rules-update.log")
grep -Fxq 'Règle ancienne à préserver' "$WORK/legacy-rules/.context/RULES.md"
[[ ! -e "$WORK/legacy-rules/.context/RULES" ]]
cmp "$WORK/legacy-rules/.skills/skill-rules/SKILL.md" "$ROOT/templates/skill-rules.md"
mkdir "$WORK/legacy-rules/.context/RULES"
printf 'index personnalisé\n' > "$WORK/legacy-rules/.context/RULES/INDEX.md"
printf 'règle personnalisée\n' > "$WORK/legacy-rules/.context/RULES/stockage.md"
(cd "$WORK/legacy-rules" && "$IA" update > "$WORK/legacy-rules-update-again.log")
grep -Fxq 'index personnalisé' "$WORK/legacy-rules/.context/RULES/INDEX.md"
grep -Fxq 'règle personnalisée' "$WORK/legacy-rules/.context/RULES/stockage.md"
grep -Fxq 'Règle ancienne à préserver' "$WORK/legacy-rules/.context/RULES.md"
cp .context/.ia.json "$WORK/stable-orchestration.json"
"$IA" update > "$WORK/update-again.log"
cmp .context/.ia.json "$WORK/stable-orchestration.json"

# A tracked older method upgrades without modifying a persisted run.
printf 'ancienne méthode\n' > "$orchestration"
old_hash=$(sha256sum "$orchestration" | cut -d' ' -f1)
json_read .context/.ia.json
j_get "$J_ROOT" files; files=$REPLY
j_get "$files" "$orchestration"; entry=$REPLY
j_set_string "$entry" file "$old_hash"; j_set_string "$entry" render "$old_hash"
j_emit "$J_ROOT" > "$WORK/old-orchestration-meta"
cp "$WORK/old-orchestration-meta" .context/.ia.json
printf 'ancien accord sans commits\n' > .context/ORCHESTRATION.md
"$IA" update > "$WORK/upgrade-orchestration.log"
cmp "$orchestration" "$ROOT/templates/skill-orchestration.md"
grep -Fxq 'ancien accord sans commits' .context/ORCHESTRATION.md

# A tracked old memory method upgrades, while a customized router requires merge.
printf 'ancienne méthode mémoire' > "$dump"
cp "$agent" "$WORK/memory-router-render"
printf 'routeur personnalisé' > "$agent"
old_hash=$(sha256sum "$dump" | cut -d' ' -f1)
json_read .context/.ia.json
j_get "$J_ROOT" files; files=$REPLY
j_get "$files" "$dump"; entry=$REPLY
j_set_string "$entry" file "$old_hash"; j_set_string "$entry" render "$old_hash"
j_get "$files" "$agent"; entry=$REPLY
j_set_string "$entry" render 'ancien routeur'
j_emit "$J_ROOT" > "$WORK/memory-meta"
cp "$WORK/memory-meta" .context/.ia.json
cp .context/PRODUCT.md "$WORK/memory-data"
"$IA" update > "$WORK/memory-upgrade.log"
cmp "$dump" "$ROOT/templates/skill-memory-dump.md"
grep -Fxq 'routeur personnalisé' "$agent"
cmp "$agent.new" "$WORK/memory-router-render"
cmp .context/PRODUCT.md "$WORK/memory-data"
if "$IA" update --adopt > "$WORK/memory-adopt-failed.log" 2>&1; then exit 1; fi
mv "$agent.new" "$agent"
"$IA" update --adopt > "$WORK/memory-adopt.log"
printf 'mémoire personnalisée ancienne' > "$dump"
json_read .context/.ia.json
j_get "$J_ROOT" files; files=$REPLY
j_get "$files" "$dump"; entry=$REPLY
j_set_string "$entry" render 'ancien rendu'
j_emit "$J_ROOT" > "$WORK/memory-custom-meta"
cp "$WORK/memory-custom-meta" .context/.ia.json
"$IA" update > "$WORK/memory-custom.log"
grep -Fxq 'mémoire personnalisée ancienne' "$dump"
cmp "$dump.new" "$ROOT/templates/skill-memory-dump.md"
grep -Fq 'si son `.new` attend une fusion' "$agent"
mv "$dump.new" "$dump"
"$IA" update --adopt > "$WORK/memory-custom-adopt.log"

# A Windows-generated metadata file must remain usable without creating duplicate keys.
json_read .context/.ia.json
j_get "$J_ROOT" files; files=$REPLY
for ((n=J_CHILD[files]; n; n=J_NEXT[n])); do J_KEY[n]=${J_KEY[n]//\//\\}; done
j_emit "$J_ROOT" > "$WORK/windows.json"
cp "$WORK/windows.json" .context/.ia.json
"$IA" update > "$WORK/windows-update.log"
json_read .context/.ia.json
j_get "$J_ROOT" files; files=$REPLY
j_get "$files" '.context/PROCESS.md'; [[ $REPLY == 0 ]]
j_get "$files" '.context\PROCESS.md'; [[ $REPLY != 0 ]]

# Ambiguous paths and invalid method entries must fail before init or update writes anything.
check_bad_metadata() {
  local label=$1 json=$2 message=$3 action before after
  local dir="$WORK/bad-$label"
  mkdir -p "$dir/.context"
  printf '%s' "$json" > "$dir/.context/.ia.json"
  printf 'ne pas modifier\n' > "$dir/.context/ARCHITECTURE.md"
  printf 'méthode existante\n' > "$dir/.context/FEASIBILITY.md"
  before=$(cd "$dir" && find . -type f -exec sha256sum {} + | sort)
  for action in init update adopt; do
    if [[ $action == adopt ]]; then
      if (cd "$dir" && "$IA" update --adopt </dev/null > "$WORK/error-$label-$action" 2>&1); then exit 1; fi
    else
      if (cd "$dir" && "$IA" "$action" </dev/null > "$WORK/error-$label-$action" 2>&1); then exit 1; fi
    fi
    grep -Fq "$message" "$WORK/error-$label-$action"
    after=$(cd "$dir" && find . -type f -exec sha256sum {} + | sort)
    [[ $after == "$before" ]]
  done
}
check_bad_metadata duplicate \
  '{"config":{},"files":{".context/PROCESS.md":{"file":"a"},".context\\PROCESS.md":{"file":"b"}}}' \
  'clés de métadonnées ambiguës'
check_bad_metadata mixed-case \
  '{"config":{},"files":{".context/PROCESS.md":{},".CONTEXT\\process.md":{}}}' \
  'clés de métadonnées ambiguës'
check_bad_metadata non-object \
  '{"config":{},"files":{"CLAUDE.md":false}}' \
  'entrée de métadonnées invalide'
check_bad_metadata invalid-file \
  '{"config":{},"files":{"CLAUDE.md":{"file":42,"render":null}}}' \
  'entrée de métadonnées invalide'
check_bad_metadata invalid-render \
  '{"config":{},"files":{"CLAUDE.md":{"file":null,"render":[]}}}' \
  'entrée de métadonnées invalide'
check_bad_metadata duplicate-field \
  '{"config":{},"files":{"CLAUDE.md":{"file":"a","file":"b"}}}' \
  'entrée de métadonnées invalide'

# Customized file is preserved; changed method creates .new and then reports it pending.
printf '\npersonnalisation\n' >> .context/FEASIBILITY.md
"$IA" update > "$WORK/custom.log"
grep -Fq 'personnalisé, aucune nouveauté' "$WORK/custom.log"
[[ ! -e .context/FEASIBILITY.md.new ]]
sed 's/"maxLoops":"5"/"maxLoops":"6"/;s/"commitFormat":"Git maison"/"commitFormat":"Autre"/' \
  .context/.ia.json > "$WORK/meta.json"
cp "$WORK/meta.json" .context/.ia.json
"$IA" update > "$WORK/merge.log"
grep -Fq 'personnalisé : nouvelle version' "$WORK/merge.log"
grep -Fq 'personnalisation' .context/FEASIBILITY.md
grep -Fq 'Au bout de 6 itérations' .context/FEASIBILITY.md.new
grep -Fq 'Respecter le format : Autre.' .context/PROCESS.md
"$IA" update > "$WORK/pending.log"
grep -Fq '.context/FEASIBILITY.md.new en attente de fusion.' "$WORK/pending.log"
cp .context/.ia.json "$WORK/before-adopt.json"
if "$IA" update --adopt > "$WORK/adopt-failed.log" 2>&1; then exit 1; fi
cmp .context/.ia.json "$WORK/before-adopt.json"

# Never overwrite a .new when a later render changes; preflight before any writes.
printf '\nmodification en cours\n' >> .context/FEASIBILITY.md.new
cp .context/FEASIBILITY.md.new "$WORK/pending-original"
cp .context/PROCESS.md "$WORK/process-original"
sed 's/"maxLoops":"6"/"maxLoops":"7"/;s/"commitFormat":"Autre"/"commitFormat":"Troisième"/' \
  .context/.ia.json > "$WORK/meta.json"
cp "$WORK/meta.json" .context/.ia.json
if "$IA" update > "$WORK/conflict.log" 2>&1; then exit 1; fi
cmp .context/FEASIBILITY.md.new "$WORK/pending-original"
cmp .context/PROCESS.md "$WORK/process-original"
cmp .context/.ia.json "$WORK/meta.json"
rm .context/FEASIBILITY.md.new
"$IA" update --adopt > "$WORK/adopt.log"
sed 's/"maxLoops":"7"/"maxLoops":"8"/' .context/.ia.json > "$WORK/meta.json"
cp "$WORK/meta.json" .context/.ia.json
"$IA" update > "$WORK/after-adopt.log"
grep -Fq 'Au bout de 8 itérations' .context/FEASIBILITY.md
[[ ! -e .context/FEASIBILITY.md.new ]]

# Missing files, preservation of unknown JSON fields and rejection of invalid metadata.
rm .skills/skill-update/SKILL.md
"$IA" update > "$WORK/create.log"
[[ -f .skills/skill-update/SKILL.md ]]
grep -Fq '+ .skills/skill-update/SKILL.md créé.' "$WORK/create.log"
cp .context/PROCESS.md "$WORK/process-original"
printf '{"config":' > .context/.ia.json
if "$IA" update > "$WORK/invalid.log" 2>&1; then exit 1; fi
cmp .context/PROCESS.md "$WORK/process-original"
[[ $(cat .context/.ia.json) == '{"config":' ]]

# clean preserves unfinished tasks, section boundaries and absent final newline.
printf '# Backlog\n- [x] terminé\n  détail\n- [ ] ouvert\n  détail\n- [x] autre\n  détail\n## Suite\nfin' > .context/BACKLOG.md
"$IA" clean > "$WORK/clean.log"
printf '# Backlog\n- [ ] ouvert\n  détail\n## Suite\nfin' > "$WORK/expected-backlog"
cmp .context/BACKLOG.md "$WORK/expected-backlog"
grep -Fq '2 tâche(s)' "$WORK/clean.log"

# A malformed package.json must not be detected by regex, and a legacy project is supported.
mkdir "$WORK/invalid-package" "$WORK/legacy" "$WORK/unknown"
cd "$WORK/invalid-package"
printf '{"name":"faux","dependencies":{"react":1}' > package.json
printf '\n%.0s' {1..16} | "$IA" init > "$WORK/invalid-package.log" 2>&1
grep -Fq 'détection Node.js ignorée' "$WORK/invalid-package.log"
! grep -Fq 'Node.js' .context/ARCHITECTURE.md
cd "$WORK/legacy"
mkdir .context
printf 'méthode personnalisée' > .context/FEASIBILITY.md
"$IA" update > "$WORK/legacy.log"
[[ -f .context/FEASIBILITY.md.new && -f .context/PROJET.md ]]
grep -Fq 'Projet sans .ia.json' "$WORK/legacy.log"
cd "$WORK/unknown"
mkdir .context
printf '%s' '{"projectName":"Pr\u00e9cision","config":{},"files":{},"extra":{"items":[null,true,12.4e2,"\uD83D\uDE80"]}}' > .context/.ia.json
"$IA" update > "$WORK/unknown.log"
json_read .context/.ia.json
j_get "$J_ROOT" extra; extra=$REPLY
j_get "$extra" items; items=$REPLY
[[ ${J_TYPE[items]} == array ]]
n=${J_CHILD[items]}
[[ ${J_VAL[n]} == null ]]; n=${J_NEXT[n]}
[[ ${J_VAL[n]} == true ]]; n=${J_NEXT[n]}
[[ ${J_VAL[n]} == 12.4e2 ]]; n=${J_NEXT[n]}
[[ ${J_VAL[n]} == 🚀 ]]
grep -Fq 'Précision' "$agent"

# Spaces, accents and glob metacharacters in cwd, CRLF input, selective re-init.
mkdir "$WORK/projet é [test]"
cd "$WORK/projet é [test]"
printf '\r\n%.0s' {1..16} | "$IA" init > "$WORK/special-init.log"
grep -Fq 'projet é [test]' "$agent"
cp .context/PROCESS.md "$WORK/special-process"
{ printf '\r\n%.0s' {1..4}; printf 'o\r\n11\r\n'; printf '\r\n%.0s' {1..18}; } |
  "$IA" init > "$WORK/special-reinit.log"
grep -Fq 'Au bout de 11 itérations' .context/FEASIBILITY.md
cmp .context/PROCESS.md "$WORK/special-process"
"$IA" update > "$WORK/special-update.log"
grep -Fq '= .context/FEASIBILITY.md à jour.' "$WORK/special-update.log"

# Node's process.cwd() uses the physical directory, not the symlink name.
mkdir -p "$WORK/symlink/physique"
link="$WORK/symlink/alias"
if ! ln -s "$WORK/symlink/physique" "$link" 2>/dev/null || [[ ! -L $link ]]; then
  rm -rf -- "$link"
  if command -v cmd.exe >/dev/null && command -v cygpath >/dev/null; then
    MSYS_NO_PATHCONV=1 cmd.exe /d /c mklink /J "$(cygpath -w "$link")" \
      "$(cygpath -w "$WORK/symlink/physique")" > /dev/null
  fi
fi
if [[ -L $link ]]; then
  (
    cd "$link"
    printf '\n%.0s' {1..16} | "$IA" init > "$WORK/symlink-init.log"
    grep -Fq 'principal pour « physique »' "$agent"
    rm .context/.ia.json "$agent"
    "$IA" update > "$WORK/symlink-update.log"
    grep -Fq 'principal pour « physique »' "$agent"
  )
  rm -f -- "$link"
else
  printf 'Test de lien symbolique ignoré : création impossible.\n' >&2
fi

# Migration of a registered legacy router preserves its content and pending merges.
mkdir "$WORK/old"
cd "$WORK/old"
mkdir .context
printf 'règle personnalisée\n' > CLAUDE.md
printf '{"projectName":"Ancien","config":{},"files":{"CLAUDE.md":{"file":"old","render":"old"}}}' > .context/.ia.json
printf 'fusion en cours\n' > CLAUDE.md.new
if "$IA" update > "$WORK/old-pending.log" 2>&1; then exit 1; fi
[[ -f CLAUDE.md && ! -e .context/CLAUDE.md.legacy ]]
grep -Fq 'CLAUDE.md.new existe encore' "$WORK/old-pending.log"
rm CLAUDE.md.new
"$IA" update > "$WORK/old-update.log"
[[ ! -e CLAUDE.md && -f $agent ]]
grep -Fq 'règle personnalisée' .context/CLAUDE.md.legacy
json_read .context/.ia.json
j_get "$J_ROOT" files; files=$REPLY
j_get "$files" CLAUDE.md; [[ $REPLY == 0 ]]
j_get "$files" "$agent"; [[ $REPLY != 0 ]]
j_get "$files" "$orchestration"; ((REPLY != 0))
[[ -f $orchestration ]]
j_get "$files" "$wrapper"; ((REPLY != 0))
[[ -f $wrapper ]]
"$IA" update > "$WORK/old-repeat.log"
grep -Fq 'règle personnalisée' .context/CLAUDE.md.legacy

mkdir "$WORK/untracked"
cd "$WORK/untracked"
mkdir .context
printf 'autre configuration\n' > CLAUDE.md
"$IA" update > "$WORK/untracked.log"
[[ -f CLAUDE.md && -f $agent ]]
grep -Fq 'non identifié conservé' "$WORK/untracked.log"

# Existing projects get discoverable wrappers; untracked and customized skills are never overwritten.
mkdir "$WORK/skills-existing"
cd "$WORK/skills-existing"
mkdir -p .context .github/skills/concevoir .github/skills/cas-1 .github/skills/orchestrer
printf 'skill personnelle\n' > .github/skills/concevoir/SKILL.md
printf 'orchestrer personnel\n' > .github/skills/orchestrer/SKILL.md
printf 'ancien fichier utilisateur\n' > .github/skills/cas-1/SKILL.md
"$IA" update > "$WORK/skills-update.log"
grep -Fxq 'skill personnelle' .github/skills/concevoir/SKILL.md
grep -Fxq 'orchestrer personnel' "$wrapper"
cmp "$wrapper.new" "$ROOT/templates/orchestrer.md"
cp .context/.ia.json "$WORK/wrapper-before-adopt"
if "$IA" update --adopt > "$WORK/wrapper-adopt.log" 2>&1; then exit 1; fi
cmp .context/.ia.json "$WORK/wrapper-before-adopt"
printf 'fusion orchestrer\n' > "$wrapper.new"
"$IA" update > "$WORK/wrapper-pending.log"
grep -Fxq 'fusion orchestrer' "$wrapper.new"
grep -Fxq 'orchestrer personnel' "$wrapper"

# Migrating an existing untracked orchestration skill never overwrites it or its data.
mkdir "$WORK/orchestration-existing"
cd "$WORK/orchestration-existing"
mkdir -p .context .skills/skill-orchestration
printf 'état en cours\n' > .context/ORCHESTRATION.md
printf 'règle locale\n' > .skills/skill-orchestration/SKILL.md
"$IA" update > "$WORK/orchestration-migrate.log"
grep -Fxq 'règle locale' .skills/skill-orchestration/SKILL.md
grep -Fxq 'état en cours' .context/ORCHESTRATION.md
cmp .skills/skill-orchestration/SKILL.md.new "$ROOT/templates/skill-orchestration.md"
cp .context/.ia.json "$WORK/orchestration-before-adopt"
if "$IA" update --adopt > "$WORK/orchestration-adopt.log" 2>&1; then exit 1; fi
cmp .context/.ia.json "$WORK/orchestration-before-adopt"
printf 'fusion locale\n' > .skills/skill-orchestration/SKILL.md.new
"$IA" update > "$WORK/orchestration-pending.log"
grep -Fxq 'fusion locale' .skills/skill-orchestration/SKILL.md.new
grep -Fxq 'règle locale' .skills/skill-orchestration/SKILL.md
cd "$WORK/skills-existing"
grep -Fxq 'ancien fichier utilisateur' .github/skills/cas-1/SKILL.md
cmp .github/skills/concevoir/SKILL.md.new "$ROOT/templates/concevoir.md"
for name in coder recetter retouche; do cmp ".github/skills/$name/SKILL.md" "$ROOT/templates/$name.md"; done
printf 'fusion personnelle\n' > .github/skills/concevoir/SKILL.md.new
"$IA" update > "$WORK/skills-conflict.log"
grep -Fq 'SKILL.md.new en attente de fusion' "$WORK/skills-conflict.log"
grep -Fxq 'fusion personnelle' .github/skills/concevoir/SKILL.md.new
grep -Fxq 'skill personnelle' .github/skills/concevoir/SKILL.md

batch="$WORK/batch"
export XDG_STATE_HOME="$batch/state"
mkdir -p "$batch/tracked"
cd "$batch/tracked"
printf '\n%.0s' {1..16} | "$IA" init > "$WORK/batch-init.log"
cp -a "$batch/tracked" "$batch/cloned"
printf 'Personnalisation locale\n' >> "$batch/cloned/.context/PROCESS.md"
printf 'Fusion en attente\n' > "$batch/cloned/.context/PROCESS.md.new"
if "$IA" update-all --scan "$batch" > "$WORK/batch-update.log"; then exit 1; fi
grep -Fq "Actions humaines requises :" "$WORK/batch-update.log"
grep -Fq "$batch/cloned : .context/PROCESS.md.new" "$WORK/batch-update.log"
[[ -f $batch/cloned/.context/PROCESS.md.new ]]
grep -Fxq 'Fusion en attente' "$batch/cloned/.context/PROCESS.md.new"
grep -Fq "$batch/tracked" "$XDG_STATE_HOME/bootstrap-ai/repos.json"
grep -Fq "$batch/cloned" "$XDG_STATE_HOME/bootstrap-ai/repos.json"
"$IA" update-all --dry-run > "$WORK/batch-dry-run.log"
grep -Fq "Aperçu : $batch/tracked" "$WORK/batch-dry-run.log"
grep -Fq "Aperçu : $batch/cloned" "$WORK/batch-dry-run.log"
printf 'Tests Linux OK\n'
