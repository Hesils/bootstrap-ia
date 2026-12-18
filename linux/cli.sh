#!/usr/bin/env bash

IA_VERSION=1.9.0
STEPS=(
  '.context/ARCHITECTURE.md' '.context/PRODUCT.md' '.context/DECISIONS.md'
  '.context/PROJET.md' '.context/FEASIBILITY.md' '.context/PROCESS.md'
  '.context/RULES/general.md' '.context/BACKLOG.md'
  '.skills/skill-feasibility/SKILL.md' '.skills/skill-execution/SKILL.md'
  '.skills/skill-qa-audit/SKILL.md' '.skills/skill-migration/SKILL.md'
  '.skills/skill-memory-dump/SKILL.md' '.skills/skill-update/SKILL.md' '.github/agents/ia.agent.md'
  '.github/skills/concevoir/SKILL.md' '.github/skills/coder/SKILL.md'
  '.github/skills/recetter/SKILL.md' '.github/skills/retouche/SKILL.md'
  '.skills/skill-orchestration/SKILL.md'
  '.github/skills/orchestrer/SKILL.md'
  '.context/RULES/INDEX.md' '.skills/skill-rules/SKILL.md'
  '.skills/skill-clarification/SKILL.md'
)
TEMPLATES=(architecture product decisions projet feasibility process rules backlog
  skill-feasibility skill-execution skill-qa-audit skill-migration skill-memory-dump skill-update claude
  concevoir coder recetter retouche skill-orchestration orchestrer rules-index skill-rules skill-clarification)
METHODS=(4 5 8 9 10 11 12 13 14 15 16 17 18 19 20 22 23)

die() { printf 'Erreur : %s\n' "$*" >&2; return 1; }

ask() {
  printf '%s' "$1"
  IFS= read -r REPLY || { die 'entrée interrompue ; initialisation arrêtée.'; return 1; }
  REPLY=${REPLY%$'\r'}
}

read_file() {
  local bytes
  bytes=$(wc -c < "$1") || return 1
  REPLY=$(cat -- "$1" && printf '\001') || return 1
  REPLY=${REPLY%$'\001'}
  ((${#REPLY} == bytes))
}

load_meta() {
  local path=.context/.ia.json i
  LEGACY=0
  if [[ -e $path || -L $path ]]; then
    json_read "$path" || { die "$path illisible, JSON invalide ou caractère non représentable ; aucun remplacement."; return 1; }
    [[ ${J_TYPE[J_ROOT]} == object ]] || { die "$path doit contenir un objet JSON."; return 1; }
  else
    LEGACY=1 J_COUNT=0
    J_TYPE=() J_CHILD=() J_LAST=() J_NEXT=() J_KEY=() J_VAL=()
    j_new object; J_ROOT=$REPLY
  fi
  j_ensure_object "$J_ROOT" config || { die 'config doit être un objet JSON.'; return 1; }
  CONFIG=$REPLY
  j_ensure_object "$J_ROOT" files || { die 'files doit être un objet JSON.'; return 1; }
  FILES=$REPLY
  for i in "${METHODS[@]}"; do
    entry_for "${STEPS[i]}" || return 1
  done
  entry_for 'CLAUDE.md' || return 1
}

save_meta() {
  local temp=".context/.ia.json.tmp.$$"
  j_set_string "$J_ROOT" version "$IA_VERSION"
  if ! j_emit "$J_ROOT" > "$temp"; then rm -f -- "$temp"; die 'écriture des métadonnées impossible.'; return 1; fi
  if ! mv -f -- "$temp" .context/.ia.json; then rm -f -- "$temp"; die 'enregistrement des métadonnées impossible.'; return 1; fi
}

registry_load() {
  local base node version repositories
  base=${XDG_STATE_HOME:-${HOME:?HOME doit être défini}/.local/state}
  [[ $base == /* ]] || { die 'XDG_STATE_HOME doit être un chemin absolu.'; return 1; }
  REGISTRY_PATH=$base/bootstrap-ai/repos.json
  REPOSITORIES=()
  [[ ! -e $REGISTRY_PATH && ! -L $REGISTRY_PATH ]] && return 0
  [[ ! -L $REGISTRY_PATH ]] || { die "Index symbolique refusé : $REGISTRY_PATH"; return 1; }
  json_read "$REGISTRY_PATH" || { die "Index illisible ou JSON invalide : $REGISTRY_PATH"; return 1; }
  [[ ${J_TYPE[J_ROOT]} == object ]] || { die "Format d'index invalide : $REGISTRY_PATH"; return 1; }
  j_get "$J_ROOT" version; version=$REPLY
  [[ $version != 0 && ${J_TYPE[version]} == literal && ${J_VAL[version]} == 1 ]] || {
    die "Version d'index non prise en charge : $REGISTRY_PATH"; return 1;
  }
  j_get "$J_ROOT" repositories; repositories=$REPLY
  [[ $repositories != 0 && ${J_TYPE[repositories]} == array ]] || {
    die "Liste de dépôts invalide : $REGISTRY_PATH"; return 1;
  }
  for ((node=J_CHILD[repositories]; node; node=J_NEXT[node])); do
    [[ ${J_TYPE[node]} == string && ${J_VAL[node]} == /* ]] || {
      die "Chemin de dépôt invalide dans $REGISTRY_PATH"; return 1;
    }
    REPOSITORIES+=("${J_VAL[node]}")
  done
}

registry_write() {
  local repo temp root list
  mkdir -p -- "$(dirname -- "$REGISTRY_PATH")" || { die "création de l'index impossible : $REGISTRY_PATH"; return 1; }
  [[ ! -L $REGISTRY_PATH ]] || { die "Index symbolique refusé : $REGISTRY_PATH"; return 1; }
  j_new object; root=$REPLY
  j_new literal; J_KEY[REPLY]=version J_VAL[REPLY]=1; j_add "$root" "$REPLY"
  j_new array; list=$REPLY; J_KEY[list]=repositories; j_add "$root" "$list"
  for repo in "${REPOSITORIES[@]}"; do
    j_new string; J_VAL[REPLY]=$repo; j_add "$list" "$REPLY"
  done
  temp="$REGISTRY_PATH.tmp.$$"
  if ! j_emit "$root" > "$temp" || ! mv -f -- "$temp" "$REGISTRY_PATH"; then
    rm -f -- "$temp"; die "enregistrement de l'index impossible : $REGISTRY_PATH"; return 1
  fi
}

canonical_directory() {
  [[ -d $1 ]] || { die "Dossier introuvable : $1"; return 1; }
  REPLY=$(cd -P -- "$1" && pwd -P) || { die "Dossier inaccessible : $1"; return 1; }
}

registry_add_current() {
  local repo existing
  canonical_directory . || return 1; repo=$REPLY
  registry_load || return 1
  for existing in "${REPOSITORIES[@]}"; do [[ $existing != "$repo" ]] || return 0; done
  REPOSITORIES+=("$repo")
  registry_write
}

get_string() {
  local parent=$1 key=$2 default=${3-} id
  j_get "$parent" "$key"; id=$REPLY
  if ((id == 0)) || [[ ${J_TYPE[id]} == literal && ${J_VAL[id]} == null ]]; then REPLY=$default
  elif [[ ${J_TYPE[id]} == string ]]; then
    REPLY=${J_VAL[id]}
    [[ -n $REPLY ]] || REPLY=$default
  elif [[ ${J_TYPE[id]} == literal ]]; then
    REPLY=${J_VAL[id]}
    j_truthy "$id" || REPLY=$default
  else die "valeur non prise en charge : $key"; return 1; fi
}

project_basename() {
  local physical
  physical=$(pwd -P && printf '\001') || { die 'répertoire physique inaccessible.'; return 1; }
  physical=${physical%$'\001'}
  physical=${physical%$'\n'}
  REPLY=${physical##*/}
}

detect_project() {
  local id dep sub i dep_id
  STACK=() SCRIPTS=() INFRA=()
  project_basename || return 1; PROJECT_NAME=$REPLY
  if [[ -f package.json ]]; then
    if json_read package.json && [[ ${J_TYPE[J_ROOT]} == object ]]; then
      get_string "$J_ROOT" name "$PROJECT_NAME" || return 1; PROJECT_NAME=$REPLY
      get_string "$J_ROOT" type CommonJS || return 1; STACK+=("Node.js ($REPLY)")
      for dep in typescript express react n8n; do
        dep_id=0
        for sub in dependencies devDependencies; do
          j_get "$J_ROOT" "$sub"; id=$REPLY
          if ((id)) && [[ ${J_TYPE[id]} == object ]]; then
            j_get "$id" "$dep"; i=$REPLY
            ((i == 0)) || dep_id=$i
          fi
        done
        if ((dep_id)) && j_truthy "$dep_id"; then
          case $dep in typescript) STACK+=(TypeScript);; express) STACK+=(Express);; react) STACK+=(React);; n8n) STACK+=(n8n);; esac
        fi
      done
      j_get "$J_ROOT" scripts; id=$REPLY
      if ((id)) && [[ ${J_TYPE[id]} == object ]]; then
        for ((i=J_CHILD[id]; i; i=J_NEXT[i])); do SCRIPTS+=("npm run ${J_KEY[i]}"); done
      fi
    else
      printf 'Attention : package.json invalide ou non représentable, détection Node.js ignorée.\n' >&2
    fi
  fi
  [[ ! -e requirements.txt ]] || STACK+=(Python)
  [[ ! -e docker-compose.yml ]] || INFRA+=('Docker Compose')
  [[ ! -e Dockerfile ]] || INFRA+=(Dockerfile)
}

j_truthy() {
  local id=$1 value=${J_VAL[$1]}
  case ${J_TYPE[id]} in
    object|array) return 0 ;;
    string) [[ -n $value ]] ;;
    literal)
      [[ $value != false && $value != null ]] || return 1
      [[ ! $value =~ ^-?0(\.0+)?([eE][+-]?[0-9]+)?$ ]] ;;
  esac
}

join_bullets() {
  local prefix=$1 suffix=$2 default=$3 item out=''
  shift 3
  for item in "$@"; do
    [[ -z $out ]] || out+=$'\n'
    out+="$prefix$item$suffix"
  done
  REPLY=${out:-$default}
}

trim_js() {
  local s=$1 w changed=1
  local -a whitespace=(' ' $'\t' $'\n' $'\r' $'\v' $'\f' $'\302\240' $'\341\232\200'
    $'\342\200\200' $'\342\200\201' $'\342\200\202' $'\342\200\203' $'\342\200\204'
    $'\342\200\205' $'\342\200\206' $'\342\200\207' $'\342\200\210' $'\342\200\211'
    $'\342\200\212' $'\342\200\250' $'\342\200\251' $'\342\200\257' $'\342\201\237'
    $'\343\200\200' $'\357\273\277')
  while ((changed)); do
    changed=0
    for w in "${whitespace[@]}"; do
      [[ -n $w ]] || continue
      if [[ $s == "$w"* ]]; then s=${s#"$w"}; changed=1; fi
      if [[ $s == *"$w" ]]; then s=${s%"$w"}; changed=1; fi
    done
  done
  REPLY=$s
}

split_bullets() {
  local text=$1 prefix=$2 default=$3 part
  local -a parts=() trimmed=()
  if [[ -z $text ]]; then REPLY=$default; return; fi
  IFS=',' read -r -a parts <<< "$text"
  [[ $text != *, ]] || parts+=('')
  for part in "${parts[@]}"; do
    trim_js "$part"; trimmed+=("$REPLY")
  done
  join_bullets "$prefix" '' "$default" "${trimmed[@]}"
}

render() {
  local name=$1 template val block
  local stacks='' db='' infra='' forbidden='' commands='' lex='' rules='' decision='' trap=''
  case $name in
    architecture)
      join_bullets '- ' '' '- À définir' "${STACK[@]}"; stacks=$REPLY
      [[ -z $DB ]] || db="- Base de données : $DB"
      join_bullets '- ' '' '- Exécution locale' "${INFRA[@]}"; infra=$REPLY
      split_bullets "$FORBIDDEN" '- ' '- Fichiers de configuration racine.'; forbidden=$REPLY
      join_bullets '- `' '`' '- `npm test`' "${SCRIPTS[@]}"; commands=$REPLY ;;
    product)
      split_bullets "$LEXIQUE" '- ' '- [À définir] : ...'; lex=$REPLY
      split_bullets "$RULES" '- **Règle :** ' '- **Validation :** Toute donnée entrante doit être validée.'; rules=$REPLY ;;
    decisions)
      if [[ -n $DECISION ]]; then decision="- **[ADR-001 - $(date '+%d/%m/%Y')] Choix :** $DECISION"
      else decision='- **[ADR-001] Initialisation :** Adoption du socle .context/ et .skills/.'; fi ;;
    rules)
      if [[ -n $TRAP ]]; then trap="- **[$(date '+%d/%m/%Y')] Initialisation :** $TRAP"
      else trap='- Aucun piège répertorié pour le moment.'; fi ;;
  esac
  read_file "$IA_HOME/templates/$name.md" || return 1; template=$REPLY
  CONTENT=''
  while [[ $template == *@@* ]]; do
    CONTENT+=${template%%@@*}; template=${template#*@@}
    [[ $template == *@@* ]] || { die "gabarit invalide : $name"; return 1; }
    val=${template%%@@*}; template=${template#*@@}
    case $val in
      PROJECTNAME) block=$PROJECT_NAME ;;
      STACK) block=$stacks ;;
      DB) block=$db ;;
      INFRA) block=$infra ;;
      FORBIDDEN) block=$forbidden ;;
      COMMANDS) block=$commands ;;
      CONCEPT) block=${CONCEPT:-Application métier} ;;
      INPUTS) block=${INPUTS:-API / Saisie utilisateur} ;;
      OUTPUTS) block=${OUTPUTS:-Base de données / Réponses HTTP} ;;
      LEXIQUE) block=$lex ;;
      RULES) block=$rules ;;
      DECISION) block=$decision ;;
      TRAP) block=$trap ;;
      MAXLOOPS) get_string "$CONFIG" maxLoops 2 || return 1; block=$REPLY ;;
      MAXFILES) get_string "$CONFIG" maxFiles 3 || return 1; block=$REPLY ;;
      COMMITFORMAT) get_string "$CONFIG" commitFormat 'Conventional Commits' || return 1; block=$REPLY ;;
      COMMIT_RULE)
        get_string "$CONFIG" commitFormat 'Conventional Commits' || return 1
        if [[ $REPLY == 'Conventional Commits' ]]; then read_file "$IA_HOME/templates/commit-rule.md" || return 1; block=$REPLY
        else block="Respecter le format : $REPLY."; fi ;;
      LANGUAGE) get_string "$CONFIG" language Français || return 1; block=$REPLY ;;
      STRICTNESS) get_string "$CONFIG" strictness '' || return 1; block=$REPLY; [[ -z $block ]] || block+=. ;;
      *) die "paramètre inconnu dans le gabarit : $val"; return 1 ;;
    esac
    CONTENT+=$block
  done
  CONTENT+=$template
}

entry_for() {
  local rel=$1 key i field field_id field_count
  ENTRY=0
  for ((i=J_CHILD[FILES]; i; i=J_NEXT[i])); do
    key=${J_KEY[i]//\\//}
    if [[ ${key,,} == "${rel,,}" ]]; then
      if ((ENTRY)); then
        die "clés de métadonnées ambiguës pour $rel ; corrigez .ia.json."
        return 1
      fi
      ENTRY=$i
    fi
  done
  if ((ENTRY)); then
    if [[ ${J_TYPE[ENTRY]} != object ]]; then
      die "entrée de métadonnées invalide : $rel"
      return 1
    fi
    for field in file render; do
      field_count=0
      for ((field_id=J_CHILD[ENTRY]; field_id; field_id=J_NEXT[field_id])); do
        [[ ${J_KEY[field_id]} == "$field" ]] || continue
        ((field_count+=1))
        if ((field_count > 1)) || {
          [[ ${J_TYPE[field_id]} != string ]] &&
          [[ ${J_TYPE[field_id]} != literal || ${J_VAL[field_id]} != null ]]
        }; then
          die "entrée de métadonnées invalide : $rel.$field doit être unique, chaîne ou null."
          return 1
        fi
      done
    done
  fi
  return 0
}

record_entry() {
  local rel=$1 filehash=$2 renderhash=$3
  entry_for "$rel" || return 1
  if ((ENTRY == 0)); then
    j_new object; ENTRY=$REPLY; J_KEY[ENTRY]=$rel; j_add "$FILES" "$ENTRY"
  fi
  if [[ $filehash == null ]]; then
    j_get "$ENTRY" file; local f=$REPLY
    if ((f == 0)); then j_new literal; f=$REPLY; J_KEY[f]=file; j_add "$ENTRY" "$f"; fi
    J_TYPE[f]=literal J_VAL[f]=null
  else j_set_string "$ENTRY" file "$filehash"; fi
  j_set_string "$ENTRY" render "$renderhash"
}

digest_file() { local sum; sum=$(sha256sum -- "$1") || return 1; REPLY=${sum%% *}; }
digest_content() { local sum; sum=$(printf '%s' "$CONTENT" | sha256sum) || return 1; REPLY=${sum%% *}; }

ia_init() {
  local i rel name answer
  detect_project || return 1
  printf '\n=== Initialisation de l'\''écosystème IA (.context/ & .skills/) pour : %s ===\n\n' "$PROJECT_NAME"
  load_meta || return 1
  j_set_string "$J_ROOT" projectName "$PROJECT_NAME"
  DB='' FORBIDDEN='' CONCEPT='' INPUTS='' OUTPUTS='' LEXIQUE='' RULES='' DECISION='' TRAP=''
  for ((i=0; i<${#STEPS[@]}; i++)); do
    rel=${STEPS[i]} name=${TEMPLATES[i]}
    mkdir -p -- "$(dirname -- "$rel")" || return 1
    if [[ -e $rel || -L $rel ]]; then
      ask "Le fichier $rel existe déjà. Écraser ? (o/N) : " || return 1
      answer=${REPLY,,}
      if [[ $answer != o ]]; then printf -- '-> %s ignoré.\n\n' "$rel"; continue; fi
    fi
    printf '\n--- Configuration de %s ---\n' "$rel"
    case $name in
      architecture)
        ask 'Base de données utilisée (ex: PostgreSQL) : ' || return 1; DB=$REPLY
        ask 'Précisions hébergement/infra (ex: VPS Linux) : ' || return 1; [[ -z $REPLY ]] || INFRA+=("$REPLY")
        ask 'Commande de test principale (ex: npm test) : ' || return 1; [[ -z $REPLY ]] || SCRIPTS=("$REPLY" "${SCRIPTS[@]}")
        ask 'Fichiers "No-Touch" (ex: .env, migrations/) : ' || return 1; FORBIDDEN=$REPLY ;;
      product)
        ask 'Pitch du produit en 1 phrase : ' || return 1; CONCEPT=$REPLY
        ask "Canaux d'entrée (ex: API REST, Webhooks) : " || return 1; INPUTS=$REPLY
        ask 'Canaux de sortie (ex: BDD, Emails) : ' || return 1; OUTPUTS=$REPLY
        ask 'Termes / Acronymes métier clés (ex: AAL: Attestation) : ' || return 1; LEXIQUE=$REPLY
        ask 'Règles métier immuables (ex: Pas de suppression BDD) : ' || return 1; RULES=$REPLY ;;
      decisions) ask 'Une décision d'\''architecture stratégique : ' || return 1; DECISION=$REPLY ;;
      feasibility) ask 'Nb max d'\''aller-retours IA avant décision humaine (ex: 2) : ' || return 1; j_set_string "$CONFIG" maxLoops "${REPLY:-2}" ;;
      process)
        ask 'Nb max de fichiers modifiés par ticket (Défaut: 3) : ' || return 1; j_set_string "$CONFIG" maxFiles "${REPLY:-3}"
        ask 'Format des commits (ex: Conventional Commits) : ' || return 1; j_set_string "$CONFIG" commitFormat "${REPLY:-Conventional Commits}" ;;
      rules) ask 'Piège technique récurrent connu (optionnel) : ' || return 1; TRAP=$REPLY ;;
      claude)
        ask "Langue de travail de l'assistant (Défaut: Français) : " || return 1; j_set_string "$CONFIG" language "${REPLY:-Français}"
        ask 'Interdictions spécifiques (ex: 0 push main) : ' || return 1; j_set_string "$CONFIG" strictness "$REPLY" ;;
    esac
    render "$name" || return 1
    printf '%s' "$CONTENT" > "$rel" || return 1
    case $i in 4|5|8|9|10|11|12|13|14|15|16|17|18|19|20|22)
      digest_content || return 1; record_entry "$rel" "$REPLY" "$REPLY" || return 1 ;;
    esac
    printf '✔ %s généré.\n' "$rel"
  done
  save_meta || return 1
  registry_add_current || return 1
  [[ ! -e CLAUDE.md && ! -L CLAUDE.md ]] || printf 'Attention : CLAUDE.md existant conservé ; il peut rester chargé automatiquement. Vérifiez-le manuellement.\n'
  printf '\n✅ Architecture générée avec succès. Tapez "ia help" pour voir l'\''antisèche.\n'
}

ia_update() {
  local adopt=0 arg i rel next hash current entryfile entryrender pending merges=0 idx legacy_entry legacy_move=0
  local -a NEXT=() HASH=() ACTION=() OLD=()
  for arg in "$@"; do [[ $arg != --adopt ]] || adopt=1; done
  [[ -d .context ]] || { die 'Aucun dossier .context/ ici : lancez "ia init" d'\''abord.'; return 1; }
  load_meta || return 1
  entry_for 'CLAUDE.md' || return 1; legacy_entry=$ENTRY
  if ((legacy_entry)) && [[ -e CLAUDE.md.new || -L CLAUDE.md.new ]]; then
    die 'CLAUDE.md.new existe encore : fusionnez-le avant la migration.'; return 1
  fi
  if ((legacy_entry)) && [[ -e CLAUDE.md || -L CLAUDE.md ]]; then
    ((adopt == 0)) || { die 'Migrez d’abord CLAUDE.md avec ia update avant --adopt.'; return 1; }
    [[ -f CLAUDE.md && ! -L CLAUDE.md && -r CLAUDE.md ]] || { die 'CLAUDE.md illisible ou lien symbolique : migration manuelle requise.'; return 1; }
    [[ ! -e .context/CLAUDE.md.legacy && ! -L .context/CLAUDE.md.legacy ]] || { die '.context/CLAUDE.md.legacy existe déjà : migration manuelle requise.'; return 1; }
    legacy_move=1
  elif [[ -e CLAUDE.md || -L CLAUDE.md ]]; then
    printf 'Attention : CLAUDE.md non identifié conservé ; il peut rester chargé automatiquement. Vérifiez-le manuellement.\n'
  fi
  project_basename || return 1
  get_string "$J_ROOT" projectName "$REPLY" || return 1; PROJECT_NAME=$REPLY
  for i in "${METHODS[@]}"; do
    rel=${STEPS[i]}
    render "${TEMPLATES[i]}" || return 1; NEXT[i]=$CONTENT
    digest_content || return 1; hash=$REPLY; HASH[i]=$hash
    entry_for "$rel" || return 1
    entryfile='' entryrender=''
    if ((ENTRY)); then
      get_string "$ENTRY" file '' || return 1; entryfile=$REPLY
      get_string "$ENTRY" render '' || return 1; entryrender=$REPLY
    fi
    current=''
    if [[ -e $rel || -L $rel ]]; then
      [[ -f $rel && -r $rel ]] && iconv -f UTF-8 -t UTF-8 "$rel" >/dev/null 2>&1 || { die "$rel illisible ou non UTF-8."; return 1; }
      digest_file "$rel" || return 1; current=$REPLY
    fi
    if ((adopt)); then
      [[ ! -e $rel.new && ! -L $rel.new ]] || { die "$rel.new existe encore : fusionnez d'abord (Cas 0.3)."; return 1; }
      ACTION[i]=adopt OLD[i]=$current
    elif [[ -z $current ]]; then ACTION[i]=create
    elif [[ $current == "$hash" ]]; then ACTION[i]=same
    elif [[ -n $entryfile && $entryfile == "$current" ]]; then ACTION[i]=replace
    elif [[ -n $entryrender && $entryrender == "$hash" ]]; then ACTION[i]=custom
    else
      ACTION[i]=merge OLD[i]=${entryfile:-null}
      if [[ -e $rel.new || -L $rel.new ]]; then
        [[ -f $rel.new ]] && digest_file "$rel.new" && [[ $REPLY == "$hash" ]] || {
          die "$rel.new existe et diffère de la version proposée ; préservez et fusionnez ce fichier."; return 1;
        }
      fi
    fi
  done
  if ((legacy_move)); then
    mv -n -- CLAUDE.md .context/CLAUDE.md.legacy || return 1
    [[ ! -e CLAUDE.md && ! -L CLAUDE.md ]] || { die 'Migration de CLAUDE.md impossible.'; return 1; }
    printf '! Ancien CLAUDE.md conservé dans .context/CLAUDE.md.legacy : reportez manuellement ses personnalisations dans .context/PROJET.md ou l’agent.\n'
  fi
  if ((legacy_entry)); then
    local previous=0 node
    for ((node=J_CHILD[FILES]; node; node=J_NEXT[node])); do
      if ((node == legacy_entry)); then
        if ((previous)); then J_NEXT[previous]=${J_NEXT[node]}; else J_CHILD[FILES]=${J_NEXT[node]}; fi
        if ((J_LAST[FILES] == node)); then J_LAST[FILES]=$previous; fi
        break
      fi
      previous=$node
    done
  fi
  for i in "${METHODS[@]}"; do
    rel=${STEPS[i]} hash=${HASH[i]}
    case ${ACTION[i]} in
      adopt) if [[ -n ${OLD[i]} ]]; then record_entry "$rel" "${OLD[i]}" "$hash" || return 1; printf '✔ %s adopté.\n' "$rel"; fi ;;
      create) mkdir -p -- "$(dirname -- "$rel")" || return 1; printf '%s' "${NEXT[i]}" > "$rel" || return 1
              record_entry "$rel" "$hash" "$hash" || return 1; printf '+ %s créé.\n' "$rel" ;;
      same) record_entry "$rel" "$hash" "$hash" || return 1; printf '= %s à jour.\n' "$rel" ;;
      replace) printf '%s' "${NEXT[i]}" > "$rel" || return 1; record_entry "$rel" "$hash" "$hash" || return 1; printf '↑ %s mis à jour.\n' "$rel" ;;
      custom) if [[ -e $rel.new || -L $rel.new ]]; then ((merges+=1)); printf '! %s.new en attente de fusion.\n' "$rel"
              else printf '= %s personnalisé, aucune nouveauté de méthode.\n' "$rel"; fi ;;
      merge) if [[ ! -e $rel.new && ! -L $rel.new ]]; then printf '%s' "${NEXT[i]}" > "$rel.new" || return 1; fi
             record_entry "$rel" "${OLD[i]}" "$hash" || return 1; ((merges+=1))
             printf '! %s personnalisé : nouvelle version dans %s.new\n' "$rel" "$rel" ;;
    esac
  done
  ((LEGACY == 0)) || printf '\nProjet sans .ia.json : réponses de configuration inconnues, valeurs par défaut dans les .new. Le Cas 0.3 conserve celles de vos fichiers.\n'
  if ((adopt)); then
    save_meta || return 1
    registry_add_current || return 1
    printf '\n✅ Fichiers de méthode adoptés : les prochaines mises à jour seront automatiques.\n'; return
  fi
  if [[ ! -e .context/PROJET.md ]]; then
    render projet || return 1; printf '%s' "$CONTENT" > .context/PROJET.md || return 1
    printf '+ .context/PROJET.md créé (vos règles propres au projet vont ici).\n'
  fi
  save_meta || return 1
  registry_add_current || return 1
  if ((merges)); then printf '\n%d fichier(s) à fusionner. Dans votre IA : "Charge .skills/skill-update/SKILL.md et fusionne les .new" (ensuite, "Exécute le Cas 0.3" suffira).\n' "$merges"
  else printf '\n✅ Méthode à jour.\n'; fi
  if [[ -e .context/RULES.md || -L .context/RULES.md ]]; then
    printf 'Ancien .context/RULES.md conservé : demandez à l’agent sa migration guidée vers .context/RULES/ après fusion des éventuels .new.\n'
  fi
  printf 'Pensez à commiter .context/.ia.json (il mémorise la configuration et l'\''état des fichiers de méthode).\n'
}

ia_update_all() {
  local dry_run=0 root marker repo tmp count=0 failed=0 human=0 scan_errors=0 i rel had_claude
  local -a roots=() candidates=() stale=() failures=() actions=() details=()
  while (($#)); do
    case $1 in
      --dry-run) dry_run=1; shift ;;
      --scan)
        (($# >= 2)) || { die '--scan exige un dossier.'; return 1; }
        roots+=("$2"); shift 2 ;;
      *) die "Option inconnue pour update-all : $1"; return 1 ;;
    esac
  done
  registry_load || return 1
  candidates=("${REPOSITORIES[@]}")
  for root in "${roots[@]}"; do
    canonical_directory "$root" || return 1; root=$REPLY
    tmp=$(mktemp) || { die 'fichier temporaire de recherche impossible.'; return 1; }
    if ! find "$root" \
      \( -type d \( -name .git -o -name node_modules -o -name .venv -o -name vendor -o -name bin -o -name obj \) -prune \) -o \
      \( -type f -path '*/.context/.ia.json' -print0 \) > "$tmp"; then
      printf 'Attention : erreur pendant la recherche dans %s.\n' "$root" >&2
      ((scan_errors+=1))
    fi
    while IFS= read -r -d '' marker; do
      [[ -f $marker && ! -L $marker ]] || continue
      repo=${marker%/.context/.ia.json}
      canonical_directory "$repo" || { ((scan_errors+=1)); continue; }
      candidates+=("$REPLY")
    done < "$tmp"
    rm -f -- "$tmp"
  done
  REPOSITORIES=()
  for repo in "${candidates[@]}"; do
    [[ -d $repo && -f $repo/.context/.ia.json && ! -L $repo/.context/.ia.json ]] || {
      stale+=("$repo"); continue;
    }
    local duplicate=0 existing
    for existing in "${REPOSITORIES[@]}"; do [[ $existing != "$repo" ]] || duplicate=1; done
    ((duplicate)) || REPOSITORIES+=("$repo")
  done
  if ((!dry_run)); then registry_write || return 1; fi
  printf '=== Mise à jour groupée : %d dépôt(s) ===\n' "${#REPOSITORIES[@]}"
  for repo in "${REPOSITORIES[@]}"; do
    if ((dry_run)); then
      printf 'Aperçu : %s\n' "$repo"
      continue
    fi
    printf '\n--- %s ---\n' "$repo"
    had_claude=0
    [[ -e $repo/CLAUDE.md || -L $repo/CLAUDE.md ]] && had_claude=1
    if (cd -- "$repo" && ia_update); then
      ((count+=1))
    else
      ((failed+=1))
      failures+=("$repo")
    fi
    details=()
    for i in "${METHODS[@]}"; do
      rel=${STEPS[i]}
      [[ -e $repo/$rel.new || -L $repo/$rel.new ]] && details+=("$rel.new")
    done
    [[ -e $repo/CLAUDE.md.new || -L $repo/CLAUDE.md.new ]] && details+=("CLAUDE.md.new")
    [[ -e $repo/.context/RULES.md || -L $repo/.context/RULES.md ]] && details+=("migration manuelle de .context/RULES.md")
    ((had_claude)) && details+=("vérifier CLAUDE.md conservé ou migré")
    if ((${#details[@]})); then
      ((human+=1))
      actions+=("$repo : ${details[*]}")
    fi
  done
  printf '\nBilan : %d mis à jour, %d avec action humaine, %d échec(s), %d chemin(s) périmé(s).\n' \
    "$count" "$human" "$failed" "${#stale[@]}"
  if ((${#actions[@]})); then
    printf 'Actions humaines requises :\n'
    printf -- '- %s\n' "${actions[@]}"
  fi
  if ((${#failures[@]})); then
    printf 'Échecs à examiner :\n'
    printf -- '- %s\n' "${failures[@]}"
  fi
  if ((${#stale[@]})); then
    printf 'Chemins introuvables ou non initialisés (retirés de l’index) :\n'
    printf -- '- %s\n' "${stale[@]}"
  fi
  ((scan_errors == 0 && failed == 0 && human == 0))
}

ia_clean() {
  local file=.context/BACKLOG.md temp=.context/BACKLOG.md.tmp.$$ content line trimmed active=0 removed=0
  [[ -f $file && -r $file ]] || { die "Erreur lors du nettoyage : $file illisible."; return 1; }
  iconv -f UTF-8 -t UTF-8 "$file" >/dev/null 2>&1 || { die "$file n'est pas UTF-8."; return 1; }
  read_file "$file" || return 1; content=$REPLY
  : > "$temp" || return 1
  while [[ -n $content ]]; do
    if [[ $content == *$'\n'* ]]; then line=${content%%$'\n'*}; content=${content#*$'\n'}; ending=$'\n'
    else line=$content; content=''; ending=''; fi
    trim_js "$line"; trimmed=$REPLY
    if [[ $trimmed == '- [x]'* ]]; then active=1; ((removed+=1)); continue; fi
    if ((active)) && [[ $trimmed == '- [ ]'* || $line == '## '* ]]; then active=0; fi
    if ((active == 0)); then printf '%s%s' "$line" "$ending" >> "$temp" || { rm -f -- "$temp"; return 1; }; fi
  done
  mv -f -- "$temp" "$file" || return 1
  printf '✔ %d tâche(s) nettoyée(s) dans .context/BACKLOG.md.\n' "$removed"
}

ia_main() {
  command -v iconv >/dev/null && command -v sha256sum >/dev/null || { die 'iconv et sha256sum sont nécessaires.'; return 1; }
  case ${1-} in
    init) ia_init ;;
    update) shift; ia_update "$@" ;;
    update-all) shift; ia_update_all "$@" ;;
    clean) ia_clean ;;
    help) cat -- "$IA_HOME/templates/help.txt" ;;
    *) printf '%s\n' \
      "Usage : ia <commande>" \
      "" \
      "Commandes disponibles :" \
      "  ia init   : Génère .context/, .skills/ et l’agent Copilot" \
      "  ia update : Met à jour la méthode (agent, PROCESS, skills) ; crée des .new si personnalisée" \
      "            (ia update --adopt : après la fusion du Cas 0.3, rend les mises à jour automatiques)" \
      "  ia update-all [--scan DIR] [--dry-run] : Met à jour les dépôts indexés ou découverts dans DIR" \
      "  ia clean  : Purge les tâches [x] dans .context/BACKLOG.md" \
      "  ia help   : Affiche l’antisèche des Cas d’usage (Cheat Sheet)" ;;
  esac
}
