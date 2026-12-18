# SKILL: Feasibility & Backlog Refinement
**Persona :** Tech Lead & Product Owner.
## Consignes
1. **Interdiction de générer du code.**
   Avant toute modification du backlog, lis `.skills/skill-orchestration/SKILL.md` et prépare l'identification exacte des tickets de ce Cas 1.
2. Analyser la demande en lisant `.context/PROJET.md`, `.context/PRODUCT.md`, `.context/DECISIONS.md`, `.context/FEASIBILITY.md` et les règles applicables selon `.skills/skill-rules/SKILL.md` (nécessaires au point 6 du gabarit).
3. **Périmètre de lecture du code :** uniquement le ou les fichiers cibles évidents, en lecture seule, 3 max. Aucun grep ni exploration large. Si l'investigation dépasse ce cadre, déléguer à un sous-agent d'exploration pour garder le contexte propre.
4. **Tri des inconnues :**
   - Arbitrage produit/UX : poser la question à l'utilisateur.
   - Fait vérifiable dans le code (route existante, signature, comportement) : ne pas le résoudre ici. L'écrire aux points 4 ou 7 du ticket sous la forme « à vérifier en Cas 2 ».
5. Rédiger le ticket dans `.context/BACKLOG.md` en respectant scrupuleusement le gabarit de `.context/PROCESS.md` (Fichiers, Plan, Validation + 7 points). Les chemins non lus sont marqués « à confirmer en Cas 2 ». Un ticket doit tenir dans la limite d'atomicité de `.context/PROCESS.md`, en comptant uniquement les fichiers hors `.context/` : sinon le découper en plusieurs tickets dès maintenant. Lister aussi les fichiers `.context/` prévus par le plan ; leur exemption du quota ne les dispense pas des règles de périmètre et de protection. Chaque critère de « Validation » doit être vérifiable (commande ou comportement observable).
6. Si un choix d'architecture structurant est tranché, l'ajouter dans `.context/DECISIONS.md` (`[ADR-NNN - date] Titre : décision. Conséquence : …`).
7. **STOP :** Demander l'accord utilisateur avant tout passage à l'exécution.
8. **Règle d'arrêt :** après les réponses de l'utilisateur, un seul `Edit` de `.context/BACKLOG.md` pour intégrer ses arbitrages et les éventuels travaux restants convenus. Applique ensuite l'évaluation automatique du routeur avant la sélection, sans second `Edit` du backlog ; si une information à y conserver n'a pu être intégrée, signale-la. Propose ensuite la sélection selon `.skills/skill-orchestration/SKILL.md`, sans lancer l'exécution sans confirmation explicite ; puis message de clôture.