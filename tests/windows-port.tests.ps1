$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$cli = Join-Path $root 'ia.ps1'
$utf8 = New-Object Text.UTF8Encoding($false)
$scratch = Join-Path $PSScriptRoot ('windows-work-' + [guid]::NewGuid().ToString('N'))
$engine = (Get-Process -Id $PID).Path
$env:LOCALAPPDATA = Join-Path $scratch 'localappdata'
function Assert($Condition, [string]$Message) {
    if (-not $Condition) { throw "Échec : $Message" }
}
function Put([string]$Path, [string]$Text) {
    [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($Path)) | Out-Null
    [IO.File]::WriteAllText($Path, $Text, $utf8)
}
function Read([string]$Path) { return [IO.File]::ReadAllText($Path, $utf8) }
function Hash([string]$Text) {
    $sha = [Security.Cryptography.SHA256]::Create()
    try { return ([BitConverter]::ToString($sha.ComputeHash($utf8.GetBytes($Text)))).Replace('-', '').ToLowerInvariant() }
    finally { $sha.Dispose() }
}
function Run([string]$Dir, [string]$Command, [string[]]$Answers = @(), [string]$Launcher = 'file') {
    $p = New-Object Diagnostics.Process
    $p.StartInfo = New-Object Diagnostics.ProcessStartInfo
    if ($Launcher -eq 'cmd') {
        $p.StartInfo.FileName = $env:ComSpec
        $p.StartInfo.Arguments = '/d /c ""' + (Join-Path $root 'ia.cmd') + '" ' + $Command + '"'
    } elseif ($Launcher -eq 'command') {
        $p.StartInfo.FileName = $engine
        $p.StartInfo.Arguments = '-NoLogo -NoProfile -Command "& ''' + $cli.Replace("'", "''") + ''' ' + $Command + '"'
    } else {
        $p.StartInfo.FileName = $engine
        $p.StartInfo.Arguments = '-NoLogo -NoProfile -File "' + $cli + '" ' + $Command
    }
    $p.StartInfo.WorkingDirectory = $Dir
    $p.StartInfo.UseShellExecute = $false
    $p.StartInfo.RedirectStandardInput = $true
    $p.StartInfo.RedirectStandardOutput = $true
    $p.StartInfo.RedirectStandardError = $true
    $p.StartInfo.StandardOutputEncoding = $utf8
    $p.StartInfo.StandardErrorEncoding = $utf8
    $null = $p.Start()
    $inputText = if ($Answers.Count) { ($Answers -join "`n") + "`n" } else { '' }
    $bytes = $utf8.GetBytes($inputText)
    $p.StandardInput.BaseStream.Write($bytes, 0, $bytes.Length)
    $p.StandardInput.Close()
    $out = $p.StandardOutput.ReadToEnd()
    $err = $p.StandardError.ReadToEnd()
    $p.WaitForExit()
    return @{ code=$p.ExitCode; out=$out; err=$err }
}
function Meta([string]$Dir) { return (Read (Join-Path $Dir '.context\.ia.json') | ConvertFrom-Json) }
function SaveMeta([string]$Dir, $Value) { Put (Join-Path $Dir '.context\.ia.json') (ConvertTo-Json -InputObject $Value -Depth 100) }
try {
    [IO.Directory]::CreateDirectory($scratch) | Out-Null
    if ($PSVersionTable.PSVersion.Major -ge 6) {
        . (Join-Path $root 'windows\cli.ps1')
        $fallback = Parse-JsonNewtonsoft '{"date":"2024-01-02T03:04:05Z","values":[1,{"ok":true}]}'
        Assert ($fallback.date -is [string] -and $fallback.values.Count -eq 2 -and $fallback.values[1].ok) 'parseur JSON des versions pwsh antérieures'
    }
    $project = Join-Path $scratch 'projet é [test]'
    [IO.Directory]::CreateDirectory($project) | Out-Null
    $wrongProject = Join-Path $scratch 'projet é t'
    $wrongBacklog = Join-Path $wrongProject '.context\BACKLOG.md'
    Put $wrongBacklog 'projet voisin intact'
    Put (Join-Path $project 'package.json') '{"name":"Café 🤖","type":"module","dependencies":{"express":"1","react":"1"},"devDependencies":{"typescript":"1","n8n":"1"},"scripts":{"test":"x","lint":"x"}}'
    Put (Join-Path $project 'requirements.txt') ''
    Put (Join-Path $project 'Dockerfile') ''
    Put (Join-Path $project 'docker-compose.yml') ''
    $answers = @('PostgréSQL','Hébergement été','test é','a, b','Pitch école','Entrées','Sorties','un, deux','règle 1, règle 2','Décision é','0','4','Format spécial','Piège é','Français canadien','Interdit é')
    $result = Run $project 'init' $answers
    Assert ($result.code -eq 0) "init : $($result.err)"
    # Empreintes calculées à partir des gabarits du commit source, avec ces 16 réponses.
    $expected = @{
        '.context\ARCHITECTURE.md' = 'a7c4dd518d0bf97b151c35ff6d83bd878f85d1c98276fe22480322ea4355c3ae'
        '.context\PRODUCT.md' = 'd3e0690f487ce81cc5831ea1906737f20136b97bd79a77080f28e61473045e68'
        '.context\FEASIBILITY.md' = '55b2e1e56e810ed4822dfb85a68ed3aa948a66abc1fa4fe21829b2872aaebc1b'
    }
    foreach ($path in $expected.Keys) {
        Assert ((Hash (Read (Join-Path $project $path))) -ceq $expected[$path]) "rendu source : $path"
        $bytes = [IO.File]::ReadAllBytes((Join-Path $project $path))
        Assert (-not ($bytes.Length -ge 3 -and $bytes[0] -eq 0xef -and $bytes[1] -eq 0xbb -and $bytes[2] -eq 0xbf)) "BOM inattendu : $path"
    }
    $methodPaths = @('.context\FEASIBILITY.md', '.context\PROCESS.md', '.skills\skill-feasibility\SKILL.md', '.skills\skill-execution\SKILL.md', '.skills\skill-qa-audit\SKILL.md', '.skills\skill-migration\SKILL.md', '.skills\skill-memory-dump\SKILL.md', '.skills\skill-update\SKILL.md', '.github\agents\ia.agent.md', '.github\skills\concevoir\SKILL.md', '.github\skills\coder\SKILL.md', '.github\skills\recetter\SKILL.md', '.github\skills\retouche\SKILL.md', '.skills\skill-orchestration\SKILL.md', '.github\skills\orchestrer\SKILL.md', '.skills\skill-rules\SKILL.md', '.skills\skill-clarification\SKILL.md')
    foreach ($path in $methodPaths) { $expected[$path] = Hash (Read (Join-Path $project $path)) }
    $expectedJson = @(
        '{', '  "config": {', '    "maxLoops": "0",', '    "maxFiles": "4",', '    "commitFormat": "Format spécial",',
        '    "language": "Français canadien",', '    "strictness": "Interdit é"', '  },', '  "files": {'
    )
    for ($i = 0; $i -lt $methodPaths.Count; $i++) {
        $key = $methodPaths[$i].Replace('\', '\\')
        $sha = $expected[$methodPaths[$i]]
        $end = if ($i -lt $methodPaths.Count - 1) { '    },' } else { '    }' }
        $expectedJson += @("    `"$key`": {", "      `"file`": `"$sha`",", "      `"render`": `"$sha`"", $end)
    }
    $expectedJson += @('  },', '  "projectName": "Café 🤖",', '  "version": "1.9.0"', '}')
    Assert ((Read (Join-Path $project '.context\.ia.json')) -ceq ($expectedJson -join "`n")) 'JSON identique à JSON.stringify source'
    $meta = Meta $project
    Assert ($meta.version -ceq '1.9.0' -and $meta.projectName -ceq 'Café 🤖') 'nom et version'
    Assert ($meta.config.maxLoops -ceq '0' -and $meta.config.maxFiles -ceq '4' -and $meta.config.commitFormat -ceq 'Format spécial') 'configuration'
    $arch = Read (Join-Path $project '.context\ARCHITECTURE.md')
    foreach ($s in @('Node.js (module)','TypeScript','Express','React','n8n','Python','Docker Compose','Dockerfile','Hébergement été','PostgréSQL','- `test é`','- `npm run test`','- a','- b')) { Assert ($arch.Contains($s)) "détection ou réponse : $s" }
    Assert ((Read (Join-Path $project '.context\PROCESS.md')).Contains('Respecter le format : Format spécial.')) 'format personnalisé'
    $processRules = Read (Join-Path $project '.context\PROCESS.md')
    Assert ($processRules.Contains('4 fichiers modifiés max par ticket, hors `.context/`') -and $meta.config.maxFiles -ceq '4') 'quota hors contexte sans changement de configuration'
    foreach ($rule in @('sous-dossiers inclus', 'quelle que soit', 'STOP immédiat', 'ni `.skills/` ni `.github/`', 'protection, de validation et de contrôle avant commit')) {
        Assert ($processRules.Contains($rule)) "périmètre du quota : $rule"
    }
    foreach ($rule in @('tranches verticales', 'résultats observables', 'échouer car le comportement est absent', 'vert avant de passer à la tranche suivante', 'ne vérifient pas les détails internes')) {
        Assert ($processRules.Contains($rule)) "TDD vertical dans le processus : $rule"
    }
    $execution = Read (Join-Path $project '.skills\skill-execution\SKILL.md')
    foreach ($rule in @('Si le ticket validé définit déjà le travail, ne pas redemander une confirmation des seams', 'implémenter le minimum nécessaire', 'rétablir un signal fiable avant de poursuivre')) {
        Assert ($execution.Contains($rule)) "TDD vertical dans l’exécution : $rule"
    }
    foreach ($name in @('feasibility', 'execution', 'qa-audit', 'orchestration')) {
        $method = Read (Join-Path $project ".skills\skill-$name\SKILL.md")
        Assert ($method.Contains('uniquement les fichiers hors `.context/`')) "décompte cohérent : $name"
    }
    $qaRules = Read (Join-Path $project '.skills\skill-qa-audit\SKILL.md')
    Assert ($qaRules.Contains('répéter les contrôles du point 4') -and $qaRules.Contains("l'attribution au ticket sont vérifiés séparément")) 'QA contrôle le contexte aussi après le dump'
    foreach ($rule in @('deux rubriques distinctes intitulées **Spécification** et **Standards**', 'sans rejouer ni recopier les validations', "Un code smell, une heuristique ou une préférence n'est jamais un KO à lui seul", "un KO doit s'appuyer sur une exigence explicite non respectée ou un défaut observable", 'Dans chaque rubrique sans constat, écrire « aucun écart identifié »', "appliquer le contrôle d'accord du point 4")) {
        Assert ($qaRules.Contains($rule)) "revue QA séparée standards/spécification : $rule"
    }
    Assert ((Read (Join-Path $project '.skills\skill-memory-dump\SKILL.md')).Contains("Cette exclusion n'élargit pas les permissions")) 'dump exempté du quota sans permissions supplémentaires'
    Assert ((Read (Join-Path $project '.context\FEASIBILITY.md')).Contains('de 0 itérations')) 'zéro texte conservé'
    $agent = Join-Path $project '.github\agents\ia.agent.md'
    Assert (-not (Test-Path -LiteralPath (Join-Path $project 'CLAUDE.md'))) 'pas de CLAUDE.md par défaut'
    Assert ((Read $agent).StartsWith("---`nname: ia`ndescription:")) 'frontmatter agent Copilot'
    Assert ((Read $agent).Contains('Français canadien. Concision absolue, zéro bavardage. Interdit é.')) 'langue et consignes'
    Assert ((Read (Join-Path $project '.context\DECISIONS.md')).Contains('Décision é')) 'décision'
    Assert ((Read (Join-Path $project '.context\RULES\general.md')).Contains('Piège é')) 'piège'
    Assert ((Read (Join-Path $project '.context\RULES\INDEX.md')).Contains('[general.md](general.md)')) 'index des règles'
    Assert (-not (Test-Path -LiteralPath (Join-Path $project '.context\RULES.md'))) 'aucun ancien fichier à init'
    $rulesSkill = Read (Join-Path $project '.skills\skill-rules\SKILL.md')
    Assert ($rulesSkill -ceq (Read (Join-Path $root 'templates\skill-rules.md'))) 'méthode de classement'
    foreach ($rule in @('Tant que `.context/RULES.md` existe', 'environ 100 lignes', 'ne le supprime que sur ordre exprès', 'avant une écriture de règles')) {
        Assert ($rulesSkill.Contains($rule)) "classement des règles : $rule"
    }
    $clarification = Read (Join-Path $project '.skills\skill-clarification\SKILL.md')
    Assert ($clarification -ceq (Read (Join-Path $root 'templates\skill-clarification.md'))) 'parité clarification'
    foreach ($rule in @('quel que soit le cas', 'une décision à la fois', 'dans le chat', 'Contexte fonctionnel', 'Conséquences concrètes', 'Options et implications', 'Après la réponse')) {
        Assert ($clarification.Contains($rule)) "question de clarification : $rule"
    }
    Assert ((Read $agent).Contains('.skills/skill-clarification/SKILL.md')) 'routeur applique la méthode de clarification'
    Assert (@($meta.files.PSObject.Properties).Count -eq 17) 'registre méthode complet'
    $legacyRulesProject = Join-Path $scratch 'anciennes-regles'
    $legacyRules = Join-Path $legacyRulesProject '.context\RULES.md'
    Put $legacyRules 'Règle ancienne à préserver'
    $legacyUpdate = Run $legacyRulesProject 'update'
    Assert ($legacyUpdate.code -eq 0) "update ancien fichier : $($legacyUpdate.err)"
    Assert ((Read $legacyRules) -ceq 'Règle ancienne à préserver') 'ancien fichier préservé'
    Assert (-not (Test-Path -LiteralPath (Join-Path $legacyRulesProject '.context\RULES'))) 'pas de migration automatique'
    Assert ((Read (Join-Path $legacyRulesProject '.skills\skill-rules\SKILL.md')) -ceq $rulesSkill) 'méthode de migration installée'
    $customIndex = Join-Path $legacyRulesProject '.context\RULES\INDEX.md'
    $customTheme = Join-Path $legacyRulesProject '.context\RULES\stockage.md'
    Put $customIndex 'index personnalisé'
    Put $customTheme 'règle personnalisée'
    $legacyUpdate = Run $legacyRulesProject 'update'
    Assert ($legacyUpdate.code -eq 0 -and (Read $customIndex) -ceq 'index personnalisé' -and (Read $customTheme) -ceq 'règle personnalisée' -and (Read $legacyRules) -ceq 'Règle ancienne à préserver') 'données de règles préservées à update'
    $skillNames = @('concevoir', 'coder', 'recetter', 'retouche')
    foreach ($n in 1..4) {
        $name = $skillNames[$n - 1]
        $skill = Read (Join-Path $project ".github\skills\$name\SKILL.md")
        Assert ($skill.StartsWith("---`nname: $name`n") -and $skill.Contains("son Cas $n") -and $skill.Contains('.github/agents/ia.agent.md') -and $skill.Contains("demande accompagnant l'invocation") -and -not $skill.Contains('$ARGUMENTS')) "routage et texte libre du cas $n sans substitution native"
        Assert ($skill -ceq (Read (Join-Path $root "templates\$name.md"))) "parité des skills cas $n"
        Assert (-not (Test-Path -LiteralPath (Join-Path $project ".github\skills\cas-$n"))) "aucun ancien alias cas $n"
    }
    Assert ((Read (Join-Path $project '.github\skills\retouche\SKILL.md')).Contains('condition de bascule vers le Cas 1')) 'bascule cas 4'
    $orchestration = Read (Join-Path $project '.skills\skill-orchestration\SKILL.md')
    Assert ($orchestration -ceq (Read (Join-Path $root 'templates\skill-orchestration.md'))) 'parité orchestration'
    foreach ($rule in @('sans inclure les tickets préexistants', 'une validation seule', 'Cas 2 puis Cas 3', 'sous-agent indisponible', 'leurs commits normaux de clôture', 'sans redemander une approbation par ticket', 'sans exiger que le ticket purgé soit encore dans le backlog', 'diff indexé juste avant le commit', "aucune règle projet n'exige une validation supplémentaire", "état d'une exécution antérieure", 'aucun autre ticket coché', 'résultat incertain', 'outil `ask_user`', 'liste multisélection', 'hors Cas 1, aucun ticket', 'présélectionne uniquement', 'tous les autres étant décochés', 'Si la sélection est vide', 'état ouvert/fermé est ambigu', 'unique dans tout le backlog', 'liste ordonnée exacte des seuls ID sélectionnés', 'sélection seule', 'une liste complète ne sont pas disponibles')) {
        Assert ($orchestration.ToLowerInvariant().Contains($rule.ToLowerInvariant())) "règle orchestration : $rule"
    }
    Assert (-not $orchestration.Contains('approbation explicite distincte')) 'aucune approbation distincte systématique'
    Assert ((Read (Join-Path $project '.context\PROCESS.md')).Contains('En mode manuel, proposer le commit') -and (Read (Join-Path $project '.skills\skill-qa-audit\SKILL.md')).Contains('En orchestration acceptée, rendre les preuves')) 'clôture manuelle et orchestrée'
    $wrapper = Read (Join-Path $project '.github\skills\orchestrer\SKILL.md')
    Assert ($wrapper -ceq (Read (Join-Path $root 'templates\orchestrer.md')) -and $wrapper.Contains('name: orchestrer') -and $wrapper.Contains('.skills/skill-orchestration/SKILL.md') -and $wrapper.Contains("L'invocation seule ne valide aucun ticket")) 'entrée orchestrer et parité'
    Assert ((Read $agent).Contains('ne lance rien avant confirmation explicite') -and -not (Test-Path (Join-Path $project '.context\ORCHESTRATION.md'))) 'proposition sans exécution ni état créé par init'
    $dumpPath = Join-Path $project '.skills\skill-memory-dump\SKILL.md'
    $dump = Read $dumpPath
    Assert ($dump -ceq (Read (Join-Path $root 'templates\skill-memory-dump.md'))) 'parité memory-dump'
    foreach ($rule in @('établie, durable et réutilisable', 'sans chercher de sources externes', 'résultats incertains', 'Ne duplique', 'donnée sensible', 'zones protégées', 'aucune connaissance pertinente nouvelle', 'rien à conserver', 'ne modifie rien', 'ne prétends pas avoir réussi', 'sans demander de consentement supplémentaire', 'Cas 0.2 explicite', 'sans relancer cette méthode')) {
        Assert ($dump.Contains($rule)) "memory-dump : $rule"
    }
    $router = Read $agent
    foreach ($rule in @('Avant toute proposition de `/clear`', 'exécute son mode automatique', 'ne définit pas de mode automatique compatible', 'si son `.new` attend une fusion', "pour le Cas 0.2 lui-même", "avant de proposer explicitement l'orchestration", 'sans demander de `/clear` pendant le cycle')) {
        Assert ($router.Contains($rule)) "clôture du routeur : $rule"
    }
    foreach ($rule in @('chaque sous-agent Cas 2 ou Cas 3', 'sur son propre contexte', 'avant la proposition de commit', 'séparation est incertaine', 'changements éventuels survenus après un commit', "ni à celui d'un autre ticket")) {
        Assert ($orchestration.Contains($rule)) "mémoire orchestrée : $rule"
    }
    Assert ((Read (Join-Path $project '.skills\skill-qa-audit\SKILL.md')).Contains('En orchestration, retourner au coordinateur sans demander de `/clear`')) 'QA orchestrée sans clear'
    Assert ((Read (Join-Path $project '.skills\skill-feasibility\SKILL.md')).Contains('sans second `Edit` du backlog')) 'conception préserve le backlog'
    foreach ($p in $meta.files.PSObject.Properties) {
        $content = Read (Join-Path $project $p.Name)
        Assert ($p.Value.file -ceq (Hash $content) -and $p.Value.render -ceq (Hash $content)) "hash $($p.Name)"
    }
    $result = Run $project 'update'
    Assert ($result.code -eq 0 -and $result.out.Contains('Méthode à jour')) "update identique : $($result.err)"
    $stableMeta = Read (Join-Path $project '.context\.ia.json')
    $result = Run $project 'update'
    Assert ($result.code -eq 0 -and (Read (Join-Path $project '.context\.ia.json')) -ceq $stableMeta) 'métadonnées stables'
    $trackedOrch = Join-Path $project '.skills\skill-orchestration\SKILL.md'
    Put $trackedOrch 'ancienne méthode'
    Put (Join-Path $project '.context\ORCHESTRATION.md') 'ancien accord sans commits'
    $meta = Meta $project
    $meta.files.'.skills\skill-orchestration\SKILL.md'.file = Hash 'ancienne méthode'
    $meta.files.'.skills\skill-orchestration\SKILL.md'.render = Hash 'ancienne méthode'
    SaveMeta $project $meta
    $result = Run $project 'update'
    Assert ($result.code -eq 0 -and (Read $trackedOrch) -ceq $orchestration -and (Read (Join-Path $project '.context\ORCHESTRATION.md')) -ceq 'ancien accord sans commits') 'mise à jour méthode suivie sans altérer un ancien état'
    # Ancien memory-dump suivi et routeur personnalisé : mise à jour et fusion protégée.
    $oldDump = 'ancienne méthode mémoire'
    $customRouter = 'routeur personnalisé'
    Put $dumpPath $oldDump
    Put $agent $customRouter
    $meta = Meta $project
    $meta.files.'.skills\skill-memory-dump\SKILL.md'.file = Hash $oldDump
    $meta.files.'.skills\skill-memory-dump\SKILL.md'.render = Hash $oldDump
    $meta.files.'.github\agents\ia.agent.md'.render = Hash 'ancien routeur'
    SaveMeta $project $meta
    $dataBefore = Read (Join-Path $project '.context\PRODUCT.md')
    $result = Run $project 'update'
    Assert ($result.code -eq 0 -and (Read $dumpPath) -ceq $dump -and (Read $agent) -ceq $customRouter -and (Read "$agent.new") -ceq $router -and (Read (Join-Path $project '.context\PRODUCT.md')) -ceq $dataBefore) 'upgrade mémoire suivie et routeur personnalisé préservés'
    $result = Run $project 'update --adopt'
    Assert ($result.code -ne 0 -and (Read "$agent.new") -ceq $router) 'adoption bloquée pendant fusion mémoire'
    Put $agent $router
    Remove-Item -LiteralPath "$agent.new"
    $result = Run $project 'update --adopt'
    Assert ($result.code -eq 0 -and (Read $dumpPath) -ceq $dump) 'adoption après fusion mémoire'
    Put $dumpPath 'mémoire personnalisée ancienne'
    $meta = Meta $project
    $meta.files.'.skills\skill-memory-dump\SKILL.md'.render = Hash $oldDump
    SaveMeta $project $meta
    $result = Run $project 'update'
    Assert ($result.code -eq 0 -and (Read $dumpPath) -ceq 'mémoire personnalisée ancienne' -and (Read "$dumpPath.new") -ceq $dump -and (Read $agent).Contains('si son `.new` attend une fusion')) 'skill mémoire personnalisée préservée et blocage de la procédure ancienne'
    Put $dumpPath $dump
    Remove-Item -LiteralPath "$dumpPath.new"
    $result = Run $project 'update --adopt'
    Assert ($result.code -eq 0) 'adoption après fusion du memory-dump'
    $result = Run $project 'update' @() 'command'
    if ($PSVersionTable.PSVersion.Major -lt 6) {
        Assert ($result.code -ne 0 -and $result.err.Contains('ambigu')) 'refus du répertoire ambigu en invocation -Command sous PowerShell 5.1'
    } else {
        Assert ($result.code -eq 0 -and $result.out.Contains('Méthode à jour')) "invocation -Command sous pwsh : $($result.err)"
    }
    $bomFile = Join-Path $project '.context\FEASIBILITY.md'
    $bomContent = [string][char]0xfeff + (Read $bomFile)
    Put $bomFile $bomContent
    $meta = Meta $project
    $meta.files.'.context\FEASIBILITY.md'.file = Hash $bomContent
    SaveMeta $project $meta
    $result = Run $project 'update'
    Assert ($result.code -eq 0 -and -not (Test-Path -LiteralPath "$bomFile.new") -and [IO.File]::ReadAllBytes($bomFile)[0] -ne 0xef) 'hash des fichiers avec BOM'
    $meta = Meta $project
    $meta | Add-Member -NotePropertyName 'datePersonnelle' -NotePropertyValue '2024-01-02T03:04:05Z'
    SaveMeta $project $meta
    $result = Run $project 'update'
    Assert ($result.code -eq 0 -and (Read (Join-Path $project '.context\.ia.json')).Contains('"datePersonnelle": "2024-01-02T03:04:05Z"')) 'date JSON préservée'
    $customGeneratedSkill = Join-Path $project '.github\skills\retouche\SKILL.md'
    $originalGeneratedSkill = Read $customGeneratedSkill
    Put $customGeneratedSkill 'skill cas 4 personnalisée'
    $result = Run $project 'init' (@('n') * 24)
    Assert ($result.code -eq 0 -and (Meta $project).config.maxFiles -ceq '4' -and (Read $customGeneratedSkill) -ceq 'skill cas 4 personnalisée') 'réinitialisation sans écrasement'
    $meta = Meta $project
    $meta.files.'.github\skills\retouche\SKILL.md'.render = Hash 'ancien rendu'
    SaveMeta $project $meta
    $result = Run $project 'update'
    Assert ($result.code -eq 0 -and (Read $customGeneratedSkill) -ceq 'skill cas 4 personnalisée' -and (Read "$customGeneratedSkill.new") -ceq $originalGeneratedSkill) 'nouvelle version du skill personnalisé proposée sans écrasement'
    Remove-Item -LiteralPath "$customGeneratedSkill.new"
    Put $customGeneratedSkill $originalGeneratedSkill
    $result = Run $project 'update'
    Assert ($result.code -eq 0 -and -not (Test-Path -LiteralPath "$customGeneratedSkill.new")) 'retour au skill standard'
    # Une entrée POSIX doit être réutilisée et non dupliquée.
    $meta = Meta $project
    $entry = $meta.files.'.context\PROCESS.md'
    $meta.files.PSObject.Properties.Remove('.context\PROCESS.md')
    $entry.file = Hash 'ancien fichier standard'
    $entry.render = Hash 'ancien rendu'
    $meta.files | Add-Member -NotePropertyName '.context/PROCESS.md' -NotePropertyValue $entry
    SaveMeta $project $meta
    $process = Join-Path $project '.context\PROCESS.md'
    Put $process 'ancien fichier standard'
    $result = Run $project 'update'
    Assert ($result.code -eq 0 -and $result.out.Contains('mis à jour')) "mise à jour fichier non personnalisé : $($result.err)"
    $meta = Meta $project
    Assert ($null -ne $meta.files.'.context/PROCESS.md' -and $null -eq $meta.files.'.context\PROCESS.md') 'clé POSIX préservée'
    Put $process 'personnalisé é'
    $result = Run $project 'update'
    Assert ($result.code -eq 0 -and $result.out.Contains('personnalisé, aucune nouveauté') -and -not (Test-Path -LiteralPath "$process.new")) 'personnalisation sans nouveauté'
    $meta = Meta $project
    $meta.files.'.context/PROCESS.md'.render = Hash 'ancien rendu'
    SaveMeta $project $meta
    $result = Run $project 'update'
    Assert ($result.code -eq 0 -and (Test-Path -LiteralPath "$process.new") -and (Read $process) -ceq 'personnalisé é') 'création .new'
    Put "$process.new" 'fusion en cours é'
    $before = Read (Join-Path $project '.context\.ia.json')
    $result = Run $project 'update --adopt'
    Assert ($result.code -ne 0 -and $result.err.Contains('.new existe encore') -and (Read (Join-Path $project '.context\.ia.json')) -ceq $before) 'adoption refusée sans changement'
    $meta = Meta $project
    $meta.config.maxFiles = '999'
    SaveMeta $project $meta
    $result = Run $project 'update'
    Assert ($result.code -eq 0 -and (Read "$process.new") -ceq 'fusion en cours é' -and (Read $process) -ceq 'personnalisé é') '.new et original préservés malgré nouveau rendu'
    Remove-Item -LiteralPath "$process.new"
    $result = Run $project 'update --adopt'
    Assert ($result.code -eq 0 -and (Meta $project).files.'.context/PROCESS.md'.file -ceq (Hash 'personnalisé é')) "adoption : $($result.err)"
    $meta = Meta $project
    $meta.config.maxFiles = '8'
    SaveMeta $project $meta
    $result = Run $project 'update'
    Assert ($result.code -eq 0 -and (Read $process).Contains('8 fichiers modifiés max')) 'après adoption mise à jour automatique'
    $missing = Join-Path $project '.skills\skill-execution\SKILL.md'
    Remove-Item -LiteralPath $missing
    $result = Run $project 'update'
    Assert ($result.code -eq 0 -and (Test-Path -LiteralPath $missing)) 'recréation fichier manquant'
    $backlog = Join-Path $project '.context\BACKLOG.md'
    Put $backlog "Titre`r`n- [x] terminé`r`n  détail`r`n- [ ] actif`r`n  garder`r`n- [x] fini`r`n## Suite`r`nfin`r`n"
    $result = Run $project 'clean'
    Assert ($result.code -eq 0 -and (Read $backlog) -ceq "Titre`r`n- [ ] actif`r`n  garder`r`n## Suite`r`nfin`r`n") 'nettoyage et CRLF'
    $legacy = Join-Path $scratch 'legacy'
    Put (Join-Path $legacy '.context\PROCESS.md') 'ancien personnalisé'
    $result = Run $legacy 'update'
    Assert ($result.code -eq 0 -and (Test-Path (Join-Path $legacy '.context\PROCESS.md.new')) -and (Test-Path (Join-Path $legacy '.context\PROJET.md'))) 'projet historique'
    $bad = Join-Path $scratch 'invalide'
    Put (Join-Path $bad '.context\.ia.json') '{ invalide'
    $result = Run $bad 'update'
    Assert ($result.code -ne 0 -and (Read (Join-Path $bad '.context\.ia.json')) -ceq '{ invalide') 'métadonnées invalides préservées'
    Put (Join-Path $bad '.context\.ia.json') '{"config":{},"files":{"CLAUDE.md":"invalide"}}'
    $result = Run $bad 'update'
    Assert ($result.code -ne 0 -and -not (Test-Path (Join-Path $bad '.context\FEASIBILITY.md'))) 'entrée invalide détectée avant toute écriture'
    Put (Join-Path $bad '.context\.ia.json') '{"config":{},"files":{".context\\PROCESS.md":{},".context/PROCESS.md":{}}}'
    $result = Run $bad 'update'
    Assert ($result.code -ne 0 -and $result.err.Contains('ambiguës') -and -not (Test-Path (Join-Path $bad '.context\FEASIBILITY.md'))) 'clés Windows et POSIX ambiguës refusées'
    $defaults = Join-Path $scratch 'defaults'
    [IO.Directory]::CreateDirectory($defaults) | Out-Null
    $result = Run $defaults 'init' (@('') * 16)
    Assert ($result.code -eq 0 -and (Read (Join-Path $defaults '.context\PROCESS.md')).Contains('Chaque commit doit respecter ce format')) 'valeurs par défaut'
    $result = Run $defaults 'init' ((@('n') * 14) + @('o', '日本語', '0 push') + (@('n') * 9))
    Assert ($result.code -eq 0 -and (Read (Join-Path $defaults '.github\agents\ia.agent.md')).Contains('日本語. Concision') -and (Meta $defaults).config.strictness -ceq '0 push') 'écrasement interactif sélectif'
    $old = Join-Path $scratch 'ancien-routeur'
    Put (Join-Path $old '.context\.ia.json') '{"projectName":"Ancien","config":{},"files":{"CLAUDE.md":{"file":"old","render":"old"}}}'
    Put (Join-Path $old 'CLAUDE.md') 'règle personnalisée'
    Put (Join-Path $old 'CLAUDE.md.new') 'fusion en cours'
    $result = Run $old 'update'
    Assert ($result.code -ne 0 -and $result.err.Contains('CLAUDE.md.new existe encore') -and (Test-Path (Join-Path $old 'CLAUDE.md'))) 'migration bloquée par .new'
    Remove-Item -LiteralPath (Join-Path $old 'CLAUDE.md.new')
    $result = Run $old 'update'
    Assert ($result.code -eq 0 -and -not (Test-Path (Join-Path $old 'CLAUDE.md')) -and (Read (Join-Path $old '.context\CLAUDE.md.legacy')) -ceq 'règle personnalisée' -and (Test-Path (Join-Path $old '.github\agents\ia.agent.md'))) "migration préservée : $($result.err)"
    $meta = Meta $old
    Assert ($null -eq $meta.files.PSObject.Properties['CLAUDE.md'] -and $null -ne $meta.files.PSObject.Properties['.github\agents\ia.agent.md'] -and $null -ne $meta.files.PSObject.Properties['.skills\skill-orchestration\SKILL.md'] -and $null -ne $meta.files.PSObject.Properties['.github\skills\orchestrer\SKILL.md'] -and (Test-Path (Join-Path $old '.skills\skill-orchestration\SKILL.md')) -and (Test-Path (Join-Path $old '.github\skills\orchestrer\SKILL.md'))) 'registre et orchestration migrés'
    $result = Run $old 'update'
    Assert ($result.code -eq 0 -and (Read (Join-Path $old '.context\CLAUDE.md.legacy')) -ceq 'règle personnalisée') 'migration idempotente'
    $untracked = Join-Path $scratch 'routeur-inconnu'
    Put (Join-Path $untracked '.context\placeholder') ''
    Put (Join-Path $untracked 'CLAUDE.md') 'autre configuration'
    $result = Run $untracked 'update'
    Assert ($result.code -eq 0 -and $result.out.Contains('non identifié conservé') -and (Read (Join-Path $untracked 'CLAUDE.md')) -ceq 'autre configuration') 'routeur non enregistré conservé'
    $existingSkills = Join-Path $scratch 'skills-existantes'
    Put (Join-Path $existingSkills '.context\placeholder') ''
    $customSkill = Join-Path $existingSkills '.github\skills\concevoir\SKILL.md'
    Put $customSkill 'skill personnelle'
    $customOrchestrer = Join-Path $existingSkills '.github\skills\orchestrer\SKILL.md'
    Put $customOrchestrer 'orchestrer personnel'
    $oldSkill = Join-Path $existingSkills '.github\skills\cas-1\SKILL.md'
    Put $oldSkill 'ancien fichier utilisateur'
    $oldHash = Hash 'ancien fichier utilisateur'
    Put (Join-Path $existingSkills '.context\.ia.json') ('{"config":{},"files":{".github/skills/cas-1/SKILL.md":{"file":"' + $oldHash + '","render":"' + $oldHash + '"}}}')
    $result = Run $existingSkills 'update'
    Assert ($result.code -eq 0 -and (Read $customSkill) -ceq 'skill personnelle' -and (Read "$customSkill.new") -ceq (Read (Join-Path $root 'templates\concevoir.md'))) 'skill préexistante préservée avec proposition .new'
    Assert ((Read $customOrchestrer) -ceq 'orchestrer personnel' -and (Read "$customOrchestrer.new") -ceq $wrapper) 'orchestrer préexistant préservé avec proposition .new'
    $wrapperMeta = Read (Join-Path $existingSkills '.context\.ia.json')
    $result = Run $existingSkills 'update --adopt'
    Assert ($result.code -ne 0 -and (Read (Join-Path $existingSkills '.context\.ia.json')) -ceq $wrapperMeta) 'adoption bloquée pendant fusion orchestrer'
    Put "$customOrchestrer.new" 'fusion orchestrer'
    $result = Run $existingSkills 'update'
    Assert ($result.code -eq 0 -and (Read $customOrchestrer) -ceq 'orchestrer personnel' -and (Read "$customOrchestrer.new") -ceq 'fusion orchestrer') 'fusion orchestrer préservée'
    Assert ((Read $oldSkill) -ceq 'ancien fichier utilisateur' -and (Meta $existingSkills).files.'.github/skills/cas-1/SKILL.md'.file -ceq $oldHash) 'ancien fichier utilisateur et métadonnées conservés sans migration'
    foreach ($name in @('coder', 'recetter', 'retouche')) { Assert ((Read (Join-Path $existingSkills ".github\skills\$name\SKILL.md")) -ceq (Read (Join-Path $root "templates\$name.md"))) "création skill existant $name" }
    Put "$customSkill.new" 'fusion personnelle'
    $result = Run $existingSkills 'update'
    Assert ($result.code -eq 0 -and (Read $customSkill) -ceq 'skill personnelle' -and (Read "$customSkill.new") -ceq 'fusion personnelle') 'original et .new préservés'
    $existingOrchestration = Join-Path $scratch 'orchestration-existante'
    $orchFile = Join-Path $existingOrchestration '.skills\skill-orchestration\SKILL.md'
    $orchState = Join-Path $existingOrchestration '.context\ORCHESTRATION.md'
    Put $orchState 'état en cours'
    Put $orchFile 'règle locale'
    $result = Run $existingOrchestration 'update'
    Assert ($result.code -eq 0 -and (Read $orchFile) -ceq 'règle locale' -and (Read $orchState) -ceq 'état en cours' -and (Read "$orchFile.new") -ceq $orchestration) 'migration orchestration préserve données et personnalisation'
    $beforeOrchAdopt = Read (Join-Path $existingOrchestration '.context\.ia.json')
    $result = Run $existingOrchestration 'update --adopt'
    Assert ($result.code -ne 0 -and (Read (Join-Path $existingOrchestration '.context\.ia.json')) -ceq $beforeOrchAdopt) 'adoption bloquée sans altération'
    Put "$orchFile.new" 'fusion locale'
    $result = Run $existingOrchestration 'update'
    Assert ($result.code -eq 0 -and (Read "$orchFile.new") -ceq 'fusion locale' -and (Read $orchFile) -ceq 'règle locale' -and (Read $orchState) -ceq 'état en cours') 'orchestration et fusion en attente préservées'
    $empty = Join-Path $scratch 'empty'
    [IO.Directory]::CreateDirectory($empty) | Out-Null
    $result = Run $empty 'init'
    Assert ($result.code -ne 0 -and -not (Test-Path (Join-Path $empty '.context\.ia.json'))) 'entrée interrompue'
    $noContext = Join-Path $scratch 'sans-contexte'
    [IO.Directory]::CreateDirectory($noContext) | Out-Null
    $result = Run $noContext 'update'
    Assert ($result.code -ne 0 -and $result.err.Contains('Aucun dossier')) 'update sans contexte'
    $result = Run $empty 'help'
    Assert ($result.code -eq 0 -and $result.out.Contains('FRAMEWORK AGENTIQUE')) 'help'
    $cmdProject = Join-Path $scratch 'cmd é [test]'
    [IO.Directory]::CreateDirectory($cmdProject) | Out-Null
    $result = Run $cmdProject 'init' (@('') * 16) 'cmd'
    Assert ($result.code -eq 0 -and (Test-Path -LiteralPath (Join-Path $cmdProject '.context\.ia.json'))) "ia.cmd init dans un chemin à crochets : $($result.err)"
    $result = Run $cmdProject 'update' @() 'cmd'
    Assert ($result.code -eq 0 -and $result.out.Contains('Méthode à jour')) "ia.cmd update : $($result.err)"
    $cmdBacklog = Join-Path $cmdProject '.context\BACKLOG.md'
    Put $cmdBacklog "- [x] terminé`n- [ ] actif"
    $result = Run $cmdProject 'clean' @() 'cmd'
    Assert ($result.code -eq 0 -and (Read $cmdBacklog) -ceq '- [ ] actif') "ia.cmd clean : $($result.err)"
    Assert ((Read $wrongBacklog) -ceq 'projet voisin intact' -and @([IO.Directory]::GetFiles($wrongProject, '*', [IO.SearchOption]::AllDirectories)).Count -eq 1) 'aucune écriture dans le projet voisin correspondant au motif générique'

    $batchRoot = Join-Path $scratch 'batch'
    $batchState = Join-Path $batchRoot 'state'
    $env:LOCALAPPDATA = $batchState
    $tracked = Join-Path $batchRoot 'tracked'
    $cloned = Join-Path $batchRoot 'cloned'
    [IO.Directory]::CreateDirectory($tracked) | Out-Null
    $result = Run $tracked 'init' (@('') * 16)
    Assert ($result.code -eq 0) "batch init : $($result.err)"
    Copy-Item -LiteralPath $tracked -Destination $cloned -Recurse
    Put (Join-Path $cloned '.context\PROCESS.md') ((Read (Join-Path $cloned '.context\PROCESS.md')) + "`nPersonnalisation locale")
    Put (Join-Path $cloned '.context\PROCESS.md.new') 'Fusion en attente'
    $result = Run $scratch ('update-all --scan "' + $batchRoot + '"')
    Assert ($result.code -ne 0 -and $result.out.Contains('Actions humaines requises :') -and $result.out.Contains('.context\PROCESS.md.new')) "update-all rapporte les fusions humaines : $($result.out) $($result.err)"
    Assert ((Read (Join-Path $cloned '.context\PROCESS.md.new')) -ceq 'Fusion en attente') 'update-all préserve le .new existant'
    $registry = Get-Content -LiteralPath (Join-Path $batchState 'bootstrap-ai\repos.json') -Raw | ConvertFrom-Json
    Assert ($registry.repositories -contains $tracked -and $registry.repositories -contains $cloned) 'index mis à jour avec les dépôts découverts'
    $result = Run $scratch 'update-all --dry-run'
    Assert ($result.code -eq 0 -and $result.out.Contains("Aperçu : $tracked") -and $result.out.Contains("Aperçu : $cloned")) 'aperçu sans exécution'
    Write-Host "Tests Windows réussis : $engine"
} finally {
    if (Test-Path -LiteralPath $scratch) { Remove-Item -LiteralPath $scratch -Recurse -Force }
}
