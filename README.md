# bootstrap-ai

Portage sans Node.js ni npm de [bootstrap-ia](https://gitlab.com/oudjit.f/bootstrap-ia), version 1.9.0 (commit `8ca35b44956b23a473dc87e29672c76ca788ef4a`). Il génère un socle de développement piloté par une IA : des fichiers Markdown que l'agent lit, sans appeler lui-même de modèle.

## Utilisation

Récupérez le dépôt ou une archive et conservez ensemble les fichiers du programme. Placez-vous dans le projet à initialiser : les fichiers seront créés dans ce répertoire, pas dans celui du programme.

Les deux ports utilisent les mêmes gabarits de données et de méthode dans
`templates/` (UTF-8 sans BOM, fins de ligne LF). Conservez ce répertoire avec
les lanceurs et les ports : les valeurs sont interpolées littéralement, sans
réinterpréter les marqueurs présents dans les réponses. À entrées et détection
identiques, les contenus générés sont identiques ; les dates et la stack
reflètent l'environnement. Les clés de chemins des métadonnées peuvent garder
leur séparateur d'origine.

Sous Windows, avec PowerShell :

```powershell
cd C:\chemin\mon-projet
& 'C:\chemin\bootstrap-ai\ia.cmd' init
```

Sous Linux, avec Bash :

```bash
cd /chemin/mon-projet
bash /chemin/bootstrap-ai/ia init
```

Le programme utilise PowerShell natif sous Windows, ou Bash 4+ et les outils système usuels sous Linux, notamment `iconv` et `sha256sum`. Il ne nécessite ni Node.js, ni npm, ni installation de modules pour fonctionner.

Pour utiliser directement `ia` sans chemin complet, ajoutez le répertoire du programme au `PATH`.

**Windows (PowerShell), de façon persistante** (`$env:Path += ...` ne vaut que pour la session en cours) :

```powershell
$dir = 'C:\chemin\bootstrap-ai'
$user = [Environment]::GetEnvironmentVariable('Path', 'User')
if (($user -split ';') -notcontains $dir) {
    [Environment]::SetEnvironmentVariable('Path', "$user;$dir", 'User')
}
$env:Path += ";$dir"   # applique aussi à la session courante
```

Les nouveaux terminaux prendront en compte le `PATH` ; redémarrez VS Code / le terminal déjà ouverts. Alternative graphique : « Modifier les variables d'environnement pour votre compte » > `Path` > Nouveau.

Une fois le répertoire dans le `PATH`, `ia init` fonctionne directement sous PowerShell (`ia.cmd` est résolu via `PATHEXT`). 

**Optionnel** : si `ia` ne lance pas le bon programme (par exemple une ancienne installation npm de `bootstrap-ia` avec un `ia.ps1` bloqué par l'ExecutionPolicy passe avant dans le `PATH`), forcez `ia.cmd` avec une fonction persistante dans votre profil :

```powershell
if (-not (Test-Path $PROFILE)) { New-Item -ItemType File -Path $PROFILE -Force | Out-Null }
Add-Content $PROFILE "`nfunction ia { & 'C:\chemin\bootstrap-ai\ia.cmd' @args }"
. $PROFILE
```

On utilise une fonction plutôt que `Set-Alias`, car elle transmet les arguments. Si l'exécution du profil est bloquée : `Set-ExecutionPolicy -Scope CurrentUser RemoteSigned`.

**Linux (Bash), de façon persistante** :

```bash
echo 'export PATH="$PATH:/chemin/bootstrap-ai"' >> ~/.bashrc
chmod +x /chemin/bootstrap-ai/ia   # si nécessaire
```

Pour les autres commandes, remplacez `init` par :

| Commande | Effet |
|---|---|
| `init` | Détecte la stack, pose les questions et génère `.context/`, `.skills/`, l'agent et les skills Copilot dans `.github/`. |
| `update` | Met à jour les fichiers de méthode sans écraser les personnalisations. |
| `update --adopt` | Après fusion des fichiers `.new`, adopte les fichiers de méthode existants. |
| `update-all [--scan DIR] [--dry-run]` | Met à jour les projets indexés ; peut découvrir des clones sous `DIR`. |
| `clean` | Supprime du backlog les tickets cochés `[x]`. |
| `help` | Affiche l'antisèche des cas d'utilisation. |

`init` demande confirmation avant d'écraser un fichier existant. Les données du projet sont conservées lors de `update` : les règles propres au projet vont dans `.context/PROJET.md`.

`init` et `update` ajoutent le chemin du projet à un index local à l'utilisateur, distinct du dépôt : `%LOCALAPPDATA%\bootstrap-ai\repos.json` sous Windows ou `${XDG_STATE_HOME:-~/.local/state}/bootstrap-ai/repos.json` sous Linux. `ia update-all` réutilise la mise à jour normale pour chaque projet indexé. Ajoutez `--scan <dossier>` pour découvrir les clones initialisés par un autre utilisateur ou absents de l'index ; la recherche repère `.context/.ia.json`, évite les dépendances et dossiers de build usuels et ne suit pas les liens symboliques. Les projets découverts sont ajoutés à l'index. Utilisez `--dry-run` pour afficher les chemins sans modifier les dépôts ni l'index.

La commande continue après une erreur dans un dépôt et termine par un bilan. Les fichiers `.new`, les migrations documentaires connues et les échecs sont listés pour action humaine ; le code de sortie est non nul si une intervention est requise. L'index est un aide-mémoire local, pas une source de vérité : un clone hors des dossiers indexés doit être rendu visible avec `--scan`.

Les pièges techniques sont rangés dans `.context/RULES/` : `INDEX.md` décrit les thèmes et permet de ne lire que les fichiers utiles ; `general.md` accueille les pièges transversaux. La méthode `.skills/skill-rules/SKILL.md` prévoit la création de thèmes et la division des fichiers trop volumineux, avec mise à jour de l'index. Ces fichiers sont des données projet, non écrasées par `ia update`.

Pour un projet déjà initialisé, `ia update` installe la méthode mais ne migre pas les données. Demandez à l'agent **ia** de migrer `.context/RULES.md` vers `.context/RULES/` : il classe les entrées, vérifie le résultat et conserve l'ancien fichier jusqu'à un ordre explicite de suppression après validation. Tant que l'ancien fichier existe, il reste consulté pour ne pas perdre de règles. Fusionnez les éventuels `.new` avant d'utiliser la nouvelle méthode.

Sélectionnez explicitement l'agent Copilot **ia** pour appliquer la méthode (dans Copilot CLI : `/agent ia`) : elle n'est plus chargée par défaut via `CLAUDE.md`. Pour un projet déjà initialisé, `ia update` déplace le `CLAUDE.md` enregistré dans `.context/CLAUDE.md.legacy` et génère l'agent. Reportez manuellement les éventuelles personnalisations dans `.context/PROJET.md`, puis vérifiez l'agent. Un `CLAUDE.md.new` en attente doit être fusionné avant cette migration. Un `CLAUDE.md` non enregistré est conservé et peut toujours être chargé automatiquement : examinez-le manuellement.

La mise à jour compare les empreintes des fichiers de méthode à celles stockées dans `.context/.ia.json`. Un fichier non modifié peut être mis à jour automatiquement ; une nouvelle version d'un fichier personnalisé est déposée en `.new` pour fusion. Après fusion et suppression des `.new`, utilisez `update --adopt`. **Conservez et versionnez `.context/.ia.json`** : il contient la configuration et les empreintes.

Par sécurité, les métadonnées invalides sont refusées et un `.new` existant n'est pas écrasé par une nouvelle version divergente. Dans ce dernier cas, Bash arrête la mise à jour avec une erreur, tandis que PowerShell conserve le fichier en attente et poursuit les autres mises à jour. Les erreurs retournent un code non nul. Ces comportements diffèrent de certains cas de la source. Le port Bash refuse également certains caractères JSON non représentables dans ses chaînes, notamment `\u0000`.

## Cycle de travail

L'agent utilise les fichiers du dépôt comme mémoire. Les cas 1, 2 et 3 correspondent respectivement à la conception d'un ticket, son exécution et sa recette ; le cas 4 est réservé aux micro-corrections. Les cas 0.1, 0.2 et 0.3 servent à la migration documentaire, à la sauvegarde de mémoire et à la fusion des mises à jour. En mode manuel, faites un `/clear` entre chaque cas : le contexte utile est porté par les fichiers.

Avant de proposer `/clear`, l'agent charge la méthode memory-dump et évalue automatiquement son contexte courant : il conserve seulement les connaissances nouvelles, établies, durables et utiles, sans doublons ni données sensibles. S'il n'y a rien à conserver, il ne modifie rien ; il signale les blocages et respecte les protections et validations propres au projet. Cette évaluation et la mise à jour normale ne nécessitent pas d'accord supplémentaire. Le Cas 0.2 explicite conserve sa validation du résumé et ne relance pas le dump à sa clôture.

La limite de fichiers modifiés par ticket (`maxFiles`) compte uniquement les fichiers hors du dossier `.context/` à la racine du projet. Les fichiers de ce dossier et de ses sous-dossiers sont exclus, qu'ils soient modifiés par le memory-dump, le suivi du backlog ou la documentation. Avec une limite de 3, trois fichiers projet et plusieurs fichiers `.context/` respectent le quota ; quatre fichiers hors `.context/` imposent toujours un arrêt et un redécoupage. Cette exemption ne donne aucune permission supplémentaire : périmètre, protections, attribution au ticket et contrôle avant commit restent obligatoires. Les fichiers `.skills/` et `.github/` restent comptés. `ia update` diffuse cette règle sans changer la valeur configurée de `maxFiles`, avec proposition `.new` pour les fichiers de méthode personnalisés.

En orchestration, chaque sous-agent évalue son propre contexte avant de rendre la main ; la QA le fait avant la proposition de commit. Le coordinateur évalue ensuite le sien avant le `/clear` final ou à la suspension. Aucun `/clear` n'est demandé pendant le cycle ; les changements de mémoire sont attribués au bon ticket et contrôlés avant commit. Les changements survenus après un commit restent non commités et sont signalés, sans être reportés sur un autre ticket. Les contextes inaccessibles ne peuvent pas être reconstruits.

`ia update` diffuse cette évolution par les empreintes habituelles : les fichiers de méthode inchangés sont remplacés, les fichiers personnalisés reçoivent une proposition `.new` à fusionner avec le Cas 0.3. Si la skill memory-dump est indisponible, incompatible ou en attente de fusion `.new`, l'agent signale le blocage au lieu d'exécuter l'ancienne procédure. Les données `.context/` restent préservées. La version `1.9.0` des métadonnées identifie la source amont ; ce sont les empreintes qui distinguent les versions des gabarits du port.

Les skills Copilot de projet fournissent les entrées `/concevoir`, `/coder`, `/recetter` et `/retouche`, correspondant respectivement aux cas 1 à 4, ainsi que `/orchestrer`. Exemples de demande : `/concevoir ajouter une recherche`, `/coder ticket 42`, `/recetter ticket 42`, `/retouche corriger la typo dans README.md`. Le texte libre est une instruction destinée au modèle : aucune substitution native de type `$ARGUMENTS` n'est supposée. Selon le client Copilot, si le texte après la commande n'est pas transmis, invoquez d'abord le skill puis indiquez la demande dans le chat. Les skills lisent explicitement le routeur et appliquent le cas choisi ; l'agent **ia** et l'invocation en langage naturel restent utilisables. Ils ne rendent pas la méthode globale par défaut.

La skill `.skills/skill-clarification/SKILL.md` guide toutes les questions adressées à l'utilisateur : les arbitrages importants sont posés dans le chat, un par un, avec leur contexte, des exemples d'implications et les compromis des options. Les questions simples restent concises.

Sur un projet existant, `ia update` crée ces skills ; si un chemin existe déjà sans empreinte connue, il conserve l'original et propose une version `.new`. Les personnalisations et `.new` en attente suivent les mêmes règles de fusion et d'adoption que les autres fichiers de méthode. Les skills ne fonctionnent qu'avec le routeur et les fichiers de méthode du projet.

À tout moment, utilisez `/orchestrer` ou demandez à l'agent **ia** « orchestre les tickets du backlog ». L'agent scanne les tickets ouverts et utilise `ask_user` pour une multisélection. Après le Cas 1, il propose aussi l'orchestration : seuls les nouveaux tickets sont présélectionnés, les autres ouverts sont décochés et peuvent être ajoutés. Hors Cas 1, aucun ticket n'est présélectionné. Si l'outil, la multisélection ou les présélections requises sont indisponibles, ou si la sélection est vide, l'agent s'arrête ; il ne substitue pas un choix libre ou automatique. Un ID absent ou non unique ou un état ambigu bloque également la sélection.

La sélection seule ne lance rien : l'accord explicite valide la liste choisie et autorise le lancement **ainsi que les commits normaux de clôture de ces seuls tickets**. La voie manuelle reste possible et exige toujours la validation du commit. Après accord, le coordinateur délègue séquentiellement le Cas 2 puis le Cas 3 de chaque ticket à des sous-agents distincts et contrôle chaque diff avant commit. Il s'arrête sur tout blocage, divergence, résultat incertain ou indisponibilité des sous-agents, sans sauter de ticket. Les arbitrages et validations supplémentaires exigés par les règles du projet restent nécessaires ; aucun push ou publication n'est autorisé.

La liste exacte, les copies des tickets, l'accord et les résultats sont conservés dans `.context/ORCHESTRATION.md`, données projet séparées des métadonnées `.context/.ia.json`. Après `/clear`, demandez explicitement la reprise : l'agent vérifie cet état et suspend toute opération au résultat incertain. Un ancien état ne prouvant pas l'accord incluant les commits nécessite cet accord explicite avant tout commit. À la clôture réussie ou au refus terminal, le fichier est supprimé après le récapitulatif ; un état suspendu reste conservé pour permettre une reprise explicite. Les anciens états terminés ou refusés encore présents sont supprimés sans archivage avant une nouvelle proposition. `ia update` installe `.skills/skill-orchestration/SKILL.md` avec les mêmes protections de personnalisation et de fusion `.new` que les autres fichiers de méthode ; il ne modifie pas l'état d'orchestration.

Le respect des consignes dépend du modèle et de la validation humaine ; ce programme n'impose pas de garde-fou technique à l'agent.

## Vérification de parité

Les tests propres à chaque port se lancent avec `powershell.exe -NoProfile -File tests\windows-port.tests.ps1` sous Windows et `bash tests/linux-cli.sh` sous Linux.

La comparaison directe des deux ports ne nécessite pas la source Node :

```powershell
python tests\ports-parity.py --powershell powershell.exe --bash C:\chemin\vers\bash.exe
```

Le test compare tous les fichiers générés, y compris les empreintes des
métadonnées (séparateurs de chemins normalisés), et exerce les mises à jour
croisées et personnalisations. Pour vérifier aussi la migration de véritables
anciennes versions des ports, ajouter `--legacy-root C:\chemin\ancien-bootstrap-ai`
avec une copie locale complète antérieure. Il utilise un répertoire de travail
sous `tests/`, supprimé à la fin.

`tests/parity.py` compare les fichiers et transitions inchangés avec le dépôt source ; les fichiers de méthode adaptés à Copilot et à l'orchestration et les sorties d'aide sont exclus de cette comparaison. Pour ce test de développement uniquement, Python 3, Node.js et un clone local de la source sont nécessaires. Exemple sous Windows :

```powershell
python tests\parity.py --source C:\chemin\bootstrap-ia-source --node C:\chemin\node.exe --powershell powershell.exe --bash C:\chemin\bash.exe
```

## Licence

[MIT](LICENSE). Le code et les gabarits d'origine sont de Fouad OUDJIT.
