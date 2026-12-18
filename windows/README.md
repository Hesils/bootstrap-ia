# Port Windows PowerShell

Depuis le répertoire du projet à initialiser, lancer le chemin complet vers
`ia.cmd`, ou `powershell.exe -NoProfile -File <chemin>\ia.ps1 init` (également
possible avec `pwsh`). Sous PowerShell, le lanceur peut aussi être appelé avec
`& '<chemin>\ia.ps1' init`. Remplacer `init` par `update`, `update --adopt`,
`clean`, `help` ou `update-all [--scan <dossier>] [--dry-run]`. Aucune
installation Node/npm n'est nécessaire.
Conserver le répertoire commun `templates\` à la racine du dépôt avec les
deux ports : il contient les gabarits de données et de méthode partagés.

Le port est basé sur bootstrap-ia 1.9.0, commit
`8ca35b44956b23a473dc87e29672c76ca788ef4a`. L'initialisation pose les mêmes
16 questions que la source lorsque tous les fichiers sont nouveaux. Les
fichiers produits et les empreintes SHA-256 sont en UTF-8 ; les clés de
`.ia.json` en séparateurs `/` ou `\` sont reconnues et conservées.
La méthode est désormais portée par l'agent Copilot `.github\agents\ia.agent.md`,
à sélectionner explicitement. Les modalités de migration de `CLAUDE.md` sont
décrites dans le README principal.
Les entrées Copilot `/concevoir`, `/coder`, `/recetter`, `/retouche` et `/orchestrer` sont installées dans
`.github\skills\` lors de `init` ou `update` ; elles chargent explicitement
le routeur. Le texte de la demande est interprété par le modèle, sans
substitution native supposée. Les fichiers personnalisés restent préservés.
À tout moment ou après le Cas 1, `/orchestrer` sélectionne les tickets ouverts
par multisélection `ask_user`. Après Cas 1, les nouveaux sont présélectionnés ;
hors Cas 1, aucun ne l'est. Si cette interface est indisponible ou la sélection
vide, l'agent s'arrête. L'accord explicite porte sur les tickets sélectionnés,
leur lancement et leurs commits normaux de clôture. Les Cas 2 et 3
sont délégués en séquence ; le coordinateur contrôle chaque diff et sollicite
l'utilisateur pour les blocages et validations supplémentaires requises.
L'état de reprise après `/clear` est conservé dans `.context\ORCHESTRATION.md`.
Voir le README principal pour les blocages et limites.
Avant de proposer `/clear`, l'agent évalue automatiquement les connaissances
durables avec la méthode memory-dump. Les sous-agents évaluent leur propre
contexte avant de rendre la main, sans demander de `/clear` pendant le cycle.
Les fichiers de méthode personnalisés reçoivent les changements en `.new` via
`ia update` ; les protections et validations du projet restent applicables.

`init` et `update` inscrivent le projet dans l'index utilisateur
`%LOCALAPPDATA%\bootstrap-ai\repos.json`. `ia update-all` met à jour les projets
indexés ; `--scan <dossier>` découvre également les clones portant
`.context\.ia.json` sous ce dossier, puis les inscrit à l'index. La recherche
ignore les dossiers de dépendances/build usuels et ne suit pas les liens.
`--dry-run` affiche les projets ciblés sans les modifier. Les fusions `.new`,
migrations manuelles connues et erreurs sont récapitulées ; le code de sortie
est non nul lorsqu'une intervention est nécessaire.

Avec `-File`, le lanceur reprend le répertoire natif de lancement à l'aide
d'un chemin littéral : Windows PowerShell 5.1 peut sinon interpréter les
crochets comme un motif et changer silencieusement de répertoire. Dans une
session PowerShell existante, la position du fournisseur est utilisée ;
si elle est ambiguë par rapport au répertoire natif, la commande échoue sans
écrire. Dans ce cas, utiliser `ia.cmd` ou lancer `powershell.exe -File` avec
le chemin absolu de `ia.ps1` depuis le répertoire souhaité.

Différences de sécurité : un `.ia.json` invalide ou ambigu est refusé ; un
`.new` déjà présent est préservé même si le rendu a changé, ainsi que son
original, jusqu'à la fusion. L'adoption vérifie tous les `.new` avant toute
écriture. Une entrée interactive interrompue signale une erreur.

Tests, depuis la racine du dépôt :

```powershell
powershell.exe -NoProfile -File .\tests\windows-port.tests.ps1
pwsh -NoProfile -File .\tests\windows-port.tests.ps1
```

Le code source et les gabarits dérivés sont soumis à la licence reproduite dans
`windows\LICENSE`.
