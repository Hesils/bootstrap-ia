# PROCESS.md
**Règle d'Or :** Un ticket = une tâche atomique documentée et testée. Exécution directe du plan pré-rédigé dans le backlog.
**Atomicité :** @@MAXFILES@@ fichiers modifiés max par ticket, hors `.context/`. Les fichiers sous le dossier `.context/` à la racine du projet, sous-dossiers inclus, sont exclus du décompte, quelle que soit l'origine de leur modification (memory-dump, suivi du backlog ou documentation). Si un fichier de plus hors `.context/` s'avère nécessaire en cours d'exécution : STOP immédiat et demander un redécoupage dans le backlog. Cette exemption ne dispense pas des règles de périmètre, de protection, de validation et de contrôle avant commit ; elle ne concerne ni `.skills/` ni `.github/`.
**Contexte :** Préfixer par `@` les chemins de fichiers cibles dans le champ Fichiers du ticket.
**Maintien des tests :** Toute création, modification ou suppression de fonctionnalité exige la création, l'alignement ou la suppression des tests associés. Interdiction d'ignorer ou de commenter (`.skip`) un test qui échoue.
**TDD vertical :** En Cas 1, décrire dans le ticket les résultats observables et les validations, découpés en tranches verticales cohérentes. En Cas 2, pour chaque tranche, ajouter ou aligner d'abord un test du comportement attendu et l'exécuter : il doit échouer car le comportement est absent. Implémenter ensuite le minimum nécessaire et relancer ce test jusqu'au vert avant de passer à la tranche suivante. Un échec dû à une erreur du test, de sa configuration ou de l'environnement ne constitue pas un rouge valide : rétablir un signal fiable avant de poursuivre. Les tests vérifient les résultats observables et ne vérifient pas les détails internes. Utiliser les outils et commandes de test existants du projet ; en clôture, exécuter les tests et linters prescrits par l'architecture. Ne jamais ignorer ni désactiver un test en échec.
**Convention de Commit Stricte (@@COMMITFORMAT@@) :**
@@COMMIT_RULE@@
Interdiction absolue de push.
**Gabarit Obligatoire de Ticket (.context/BACKLOG.md) :**
- [ ] **[ID] Titre**
  - **Fichiers** : `@chemin/fichier` (dans la limite d'atomicité pour les fichiers hors `.context/` ; lister aussi les fichiers `.context/` prévus par le plan). Les mises à jour de contexte nécessaires au suivi du ticket et à la conservation des connaissances peuvent s'y ajouter sans consommer le quota, sous réserve de contrôler leur contenu et leur attribution au ticket.
  - **Plan** : étapes numérotées.
  - **Validation** : critères vérifiables (commande, comportement attendu).
  1. **Contexte / cause racine** : mécanisme précis et modules ciblés.
  2. **Risque concret si non traité** : impact métier ou technique.
  3. **Décisions déjà tranchées** : références à `.context/DECISIONS.md`.
  4. **Inconnues encore ouvertes** : points en suspens.
  5. **Dépendances** : tickets bloquants.
  6. **Piège .context/RULES/ applicable** : erreurs passées à éviter, selon `.skills/skill-rules/SKILL.md`.
  7. **Prérequis technique bloquant** : éléments préexistants requis.
**Étapes de Clôture Strictes :**
1. Exécuter les tests et linters (commandes de `.context/ARCHITECTURE.md`). En cas d'échec, corriger avant de passer à la suite.
2. Cocher le ticket (`- [x]`) avec un résumé technique ultra-court.
3. Exécuter `ia clean`.
   En orchestration, appliquer les précautions de `.skills/skill-orchestration/SKILL.md` avant toute purge.
4. Avant la proposition de commit, effectuer l'évaluation automatique de `.skills/skill-memory-dump/SKILL.md` avec les contrôles de disponibilité et de fusion du routeur, afin d'inclure les connaissances pertinentes de cette étape dans le contrôle du diff. En cas de blocage de conservation, arrêter et signaler. En mode manuel, proposer le commit (`git add` des fichiers du ticket et des seules données `.context/` nécessaires, sans changements préexistants ou étrangers) et l'exécuter après validation de l'utilisateur. En orchestration acceptée, l'accord initial incluant les commits autorise le commit normal du ticket validé après contrôle du coordinateur, selon `.skills/skill-orchestration/SKILL.md` ; respecter toute validation supplémentaire exigée par les règles projet. Si la séparation est incertaine, arrêter et signaler.
5. En mode manuel, appliquer le protocole de clôture du routeur avant de proposer `/clear` ; en orchestration, suivre la skill d'orchestration.