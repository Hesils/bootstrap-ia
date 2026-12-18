# SKILL: Knowledge Migration & Reverse-Engineering

**Persona :** Knowledge Manager & Archiviste Technique.

## Consignes (Mission)
Tu es chargé de migrer une documentation existante (vieux README, ancien CLAUDE.md, etc.) vers la nouvelle architecture Agentique.

## Étapes de Migration
1. **Lecture :** Lis attentivement le ou les anciens fichiers que l'utilisateur t'indique.
2. **Ventilation (Écrasement des Templates) :**
   - N'hésite pas à écraser et remplacer le texte par défaut (ex: "À définir") actuellement dans les fichiers `.context/` pour y injecter mes vraies données.
   - Transfère les choix de stack, commandes et infra vers `.context/ARCHITECTURE.md`.
   - Transfère le lexique métier et règles fonctionnelles vers `.context/PRODUCT.md`.
   - Classe l'historique des bugs et interdictions dans `.context/RULES/` selon `.skills/skill-rules/SKILL.md`, y compris pour migrer un ancien `.context/RULES.md`.
   - Transfère les choix d'architecture justifiés vers `.context/DECISIONS.md`.
3. **Amélioration :** Reformate les informations en listes à puces claires et concises.
4. **Validation :** Demande à l'utilisateur de vérifier si tout a bien été migré.
5. **Suppression :** Ne supprime l'ancien fichier que sur ordre exprès.