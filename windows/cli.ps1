$script:Utf8 = New-Object System.Text.UTF8Encoding($false, $true)
$script:TemplateDir = Join-Path (Split-Path -Parent $PSScriptRoot) 'templates'
$script:Version = '1.9.0'
$script:Registry = @(
    @{ Path = '.context\ARCHITECTURE.md'; Template = 'architecture'; Method = $false }
    @{ Path = '.context\PRODUCT.md'; Template = 'product'; Method = $false }
    @{ Path = '.context\DECISIONS.md'; Template = 'decisions'; Method = $false }
    @{ Path = '.context\PROJET.md'; Template = 'projet'; Method = $false }
    @{ Path = '.context\FEASIBILITY.md'; Template = 'feasibility'; Method = $true }
    @{ Path = '.context\PROCESS.md'; Template = 'process'; Method = $true }
    @{ Path = '.context\RULES\general.md'; Template = 'rules'; Method = $false }
    @{ Path = '.context\BACKLOG.md'; Template = 'backlog'; Method = $false }
    @{ Path = '.skills\skill-feasibility\SKILL.md'; Template = 'skill-feasibility'; Method = $true }
    @{ Path = '.skills\skill-execution\SKILL.md'; Template = 'skill-execution'; Method = $true }
    @{ Path = '.skills\skill-qa-audit\SKILL.md'; Template = 'skill-qa-audit'; Method = $true }
    @{ Path = '.skills\skill-migration\SKILL.md'; Template = 'skill-migration'; Method = $true }
    @{ Path = '.skills\skill-memory-dump\SKILL.md'; Template = 'skill-memory-dump'; Method = $true }
    @{ Path = '.skills\skill-update\SKILL.md'; Template = 'skill-update'; Method = $true }
    @{ Path = '.github\agents\ia.agent.md'; Template = 'claude'; Method = $true }
    @{ Path = '.github\skills\concevoir\SKILL.md'; Template = 'concevoir'; Method = $true }
    @{ Path = '.github\skills\coder\SKILL.md'; Template = 'coder'; Method = $true }
    @{ Path = '.github\skills\recetter\SKILL.md'; Template = 'recetter'; Method = $true }
    @{ Path = '.github\skills\retouche\SKILL.md'; Template = 'retouche'; Method = $true }
    @{ Path = '.skills\skill-orchestration\SKILL.md'; Template = 'skill-orchestration'; Method = $true }
    @{ Path = '.github\skills\orchestrer\SKILL.md'; Template = 'orchestrer'; Method = $true }
    @{ Path = '.context\RULES\INDEX.md'; Template = 'rules-index'; Method = $false }
    @{ Path = '.skills\skill-rules\SKILL.md'; Template = 'skill-rules'; Method = $true }
    @{ Path = '.skills\skill-clarification\SKILL.md'; Template = 'skill-clarification'; Method = $true }
)

function Read-Utf8([string]$Path) {
    return $script:Utf8.GetString([System.IO.File]::ReadAllBytes($Path))
}
function Write-Utf8([string]$Path, [string]$Text) {
    [System.IO.File]::WriteAllText($Path, $Text, $script:Utf8)
}
function Get-Hash([string]$Text) {
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try { return ([BitConverter]::ToString($sha.ComputeHash($script:Utf8.GetBytes($Text)))).Replace('-', '').ToLowerInvariant() }
    finally { $sha.Dispose() }
}
function Out-Line([string]$Text = '') { [Console]::Out.WriteLine($Text) }
function Ask([string]$Prompt) {
    [Console]::Out.Write($Prompt)
    $answer = [Console]::In.ReadLine()
    if ($null -eq $answer) { throw "Fin de l'entrée pendant une question ; initialisation interrompue." }
    return $answer
}
function Default-Value($Value, [string]$Default) {
    if ($null -eq $Value -or ($Value -is [string] -and $Value.Length -eq 0) -or ($Value -is [bool] -and -not $Value) -or ($Value -is [ValueType] -and $Value -isnot [bool] -and $Value -eq 0)) { return $Default }
    if ($Value -is [bool]) { return 'true' }
    if ($Value -is [ValueType]) { return [Convert]::ToString($Value, [Globalization.CultureInfo]::InvariantCulture) }
    return [string]$Value
}
function Parse-Json([string]$Text) {
    if ((Get-Command ConvertFrom-Json).Parameters.ContainsKey('DateKind')) {
        return $Text | ConvertFrom-Json -DateKind String -ErrorAction Stop
    }
    if ($PSVersionTable.PSVersion.Major -ge 6) { return Parse-JsonNewtonsoft $Text }
    return $Text | ConvertFrom-Json -ErrorAction Stop
}
function Convert-JsonToken($Token) {
    if ($Token -is [Newtonsoft.Json.Linq.JObject]) {
        $obj = [pscustomobject]@{}
        foreach ($p in $Token.Properties()) {
            if ($null -ne $obj.PSObject.Properties[$p.Name]) { throw "Clé JSON ambiguë : $($p.Name)" }
            Set-Property $obj $p.Name (Convert-JsonToken $p.Value)
        }
        return $obj
    }
    if ($Token -is [Newtonsoft.Json.Linq.JArray]) {
        $items = New-Object 'System.Collections.Generic.List[object]'
        foreach ($item in $Token.Children()) { $items.Add((Convert-JsonToken $item)) }
        return ,$items.ToArray()
    }
    return $Token.Value
}
function Parse-JsonNewtonsoft([string]$Text) {
    $settings = New-Object Newtonsoft.Json.JsonSerializerSettings
    $settings.DateParseHandling = [Newtonsoft.Json.DateParseHandling]::None
    $token = [Newtonsoft.Json.JsonConvert]::DeserializeObject($Text, [Newtonsoft.Json.Linq.JToken], $settings)
    if ($null -eq $token) { return $null }
    return Convert-JsonToken $token
}
function Render([string]$Name, [hashtable]$Values = @{}) {
    $extension = if ($Name -ceq 'help') { 'txt' } else { 'md' }
    $text = Read-Utf8 (Join-Path $script:TemplateDir "$Name.$extension")
    $replace = [System.Text.RegularExpressions.MatchEvaluator]{
        param($m)
        $key = $m.Groups[1].Value
        if (-not $Values.ContainsKey($key)) { throw "Valeur de gabarit manquante : $Name / $key" }
        return [string]$Values[$key]
    }
    return [regex]::Replace($text, '@@([A-Z_]+)@@', $replace)
}
function Set-Property($Object, [string]$Name, $Value) {
    if ($null -ne $Object.PSObject.Properties[$Name]) { $Object.$Name = $Value }
    else { $Object | Add-Member -NotePropertyName $Name -NotePropertyValue $Value }
}
function Load-Meta([string]$Path) {
    if (-not [System.IO.File]::Exists($Path)) {
        return [pscustomobject]@{ config = [pscustomobject]@{}; files = [pscustomobject]@{} }
    }
    try { $meta = Parse-Json (Read-Utf8 $Path) }
    catch { throw ".ia.json illisible ou invalide : $($_.Exception.Message)" }
    if ($null -eq $meta -or $meta -isnot [pscustomobject]) { throw '.ia.json doit contenir un objet.' }
    foreach ($key in @('config', 'files')) {
        if ($null -eq $meta.PSObject.Properties[$key]) { Set-Property $meta $key ([pscustomobject]@{}) }
        if ($null -eq $meta.$key -or $meta.$key -isnot [pscustomobject]) { throw ".ia.json : $key doit être un objet." }
    }
    foreach ($key in @('maxLoops', 'maxFiles', 'commitFormat', 'language', 'strictness')) {
        $v = $meta.config.$key
        if ($null -ne $v -and $v -isnot [string] -and $v -isnot [ValueType]) { throw ".ia.json : config.$key doit être une valeur simple." }
    }
    if ($null -ne $meta.projectName -and $meta.projectName -isnot [string]) { throw '.ia.json : projectName doit être une chaîne.' }
    return $meta
}
function Json-String([string]$Text) {
    $result = New-Object Text.StringBuilder
    $null = $result.Append('"')
    foreach ($c in $Text.ToCharArray()) {
        $n = [int]$c
        switch ($n) {
            34 { $null = $result.Append('\"') }
            92 { $null = $result.Append('\\') }
            8 { $null = $result.Append('\b') }
            9 { $null = $result.Append('\t') }
            10 { $null = $result.Append('\n') }
            12 { $null = $result.Append('\f') }
            13 { $null = $result.Append('\r') }
            default {
                if ($n -lt 32) { $null = $result.Append(('\u{0:x4}' -f $n)) }
                else { $null = $result.Append($c) }
            }
        }
    }
    $null = $result.Append('"')
    return $result.ToString()
}
function Json-Value($Value, [int]$Level) {
    if ($null -eq $Value) { return 'null' }
    if ($Value -is [string]) { return Json-String $Value }
    if ($Value -is [bool]) { if ($Value) { return 'true' } else { return 'false' } }
    if ($Value -is [ValueType]) { return [Convert]::ToString($Value, [Globalization.CultureInfo]::InvariantCulture) }
    $indent = ' ' * (2 * $Level)
    $nextIndent = ' ' * (2 * ($Level + 1))
    if ($Value -is [array]) {
        if ($Value.Count -eq 0) { return '[]' }
        $items = @($Value | ForEach-Object { $nextIndent + (Json-Value $_ ($Level + 1)) })
        return "[`n" + ($items -join ",`n") + "`n$indent]"
    }
    if ($Value -isnot [pscustomobject]) { throw 'Valeur de métadonnées non sérialisable.' }
    $properties = @($Value.PSObject.Properties)
    if ($properties.Count -eq 0) { return '{}' }
    $items = @($properties | ForEach-Object { $nextIndent + (Json-String $_.Name) + ': ' + (Json-Value $_.Value ($Level + 1)) })
    return "{`n" + ($items -join ",`n") + "`n$indent}"
}
function Save-Meta([string]$Path, $Meta) {
    Set-Property $Meta 'version' $script:Version
    Write-Utf8 $Path (Json-Value $Meta 0)
}
function Get-RepositoryRegistryPath {
      $base = if ($env:LOCALAPPDATA) { $env:LOCALAPPDATA } else { Join-Path $HOME 'AppData\Local' }
      return Join-Path $base 'bootstrap-ai\repos.json'
}
function Read-RepositoryRegistry {
      $path = Get-RepositoryRegistryPath
      if (-not [IO.File]::Exists($path)) { return @() }
      $item = Get-Item -LiteralPath $path -Force -ErrorAction Stop
      if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw "Index symbolique refusé : $path" }
      try { $registry = Parse-Json (Read-Utf8 $path) }
      catch { throw "Index illisible ou JSON invalide : $($_.Exception.Message)" }
      if ($null -eq $registry -or $registry -isnot [pscustomobject] -or $registry.version -ne 1 -or $registry.repositories -isnot [array]) {
          throw "Format d'index invalide : $path"
      }
      foreach ($repository in $registry.repositories) {
          if ($repository -isnot [string] -or -not [IO.Path]::IsPathRooted($repository)) { throw "Chemin de dépôt invalide dans $path" }
      }
      return [string[]]$registry.repositories
}
function Write-RepositoryRegistry([string[]]$Repositories) {
      $path = Get-RepositoryRegistryPath
      $directory = [IO.Path]::GetDirectoryName($path)
      [IO.Directory]::CreateDirectory($directory) | Out-Null
      if ([IO.File]::Exists($path)) {
          $item = Get-Item -LiteralPath $path -Force -ErrorAction Stop
          if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw "Index symbolique refusé : $path" }
      }
      $registry = [pscustomobject]@{ version = 1; repositories = [string[]]$Repositories }
      $temp = "$path.tmp.$([guid]::NewGuid().ToString('N'))"
      try {
          Write-Utf8 $temp (Json-Value $registry 0)
          Move-Item -LiteralPath $temp -Destination $path -Force -ErrorAction Stop
      } finally {
          if ([IO.File]::Exists($temp)) { [IO.File]::Delete($temp) }
      }
}
function Get-CanonicalDirectory([string]$Path) {
      if (-not [IO.Directory]::Exists($Path)) { throw "Dossier introuvable : $Path" }
      $full = [IO.Path]::GetFullPath($Path)
      $root = [IO.Path]::GetPathRoot($full)
      if ($full.Length -gt $root.Length) { $full = $full.TrimEnd([IO.Path]::DirectorySeparatorChar, [IO.Path]::AltDirectorySeparatorChar) }
      return $full
}
function Register-Repository([string]$Path) {
      $full = Get-CanonicalDirectory $Path
      $repositories = @(Read-RepositoryRegistry)
      foreach ($repository in $repositories) {
          if ([string]::Equals($repository, $full, [StringComparison]::OrdinalIgnoreCase)) { return }
      }
      $repositories += $full
      Write-RepositoryRegistry $repositories
}
function Find-EntryKey($Files, [string]$Path) {
    $match = $null
    foreach ($p in $Files.PSObject.Properties) {
        if ([string]::Equals($p.Name.Replace('/', '\'), $Path.Replace('/', '\'), [StringComparison]::OrdinalIgnoreCase)) {
            if ($null -ne $match) { throw "Clés de métadonnées ambiguës pour $Path ; corrigez .ia.json." }
            $match = $p.Name
        }
    }
    if ($null -eq $match) { return $Path }
    return $match
}
function Set-Entry($Meta, [string]$Key, $FileHash, [string]$RenderHash) {
    Set-Property $Meta.files $Key ([pscustomobject]@{ file = $FileHash; render = $RenderHash })
}
function Render-Method($Step, $Config, [string]$Project) {
    switch ($Step.Template) {
        'feasibility' { return Render 'feasibility' @{ MAXLOOPS = (Default-Value $Config.maxLoops '2') } }
        'process' {
            $format = Default-Value $Config.commitFormat 'Conventional Commits'
            $rules = if ($format -ceq 'Conventional Commits') {
                Read-Utf8 (Join-Path $script:TemplateDir 'commit-rule.md')
            } else { "Respecter le format : $format." }
            return Render 'process' @{ MAXFILES = (Default-Value $Config.maxFiles '3'); COMMITFORMAT = $format; COMMIT_RULE = $rules }
        }
        'claude' {
            $strict = Default-Value $Config.strictness ''
            if ($strict) { $strict += '.' }
            return Render 'claude' @{ PROJECTNAME = $Project; LANGUAGE = (Default-Value $Config.language 'Français'); STRICTNESS = $strict }
        }
        default { return Render $Step.Template }
    }
}
function Get-Detected([string]$Cwd) {
    $result = @{ stack = (New-Object 'System.Collections.Generic.List[string]'); scripts = (New-Object 'System.Collections.Generic.List[string]'); infra = (New-Object 'System.Collections.Generic.List[string]'); projectName = $null; hasGit = (Test-Path -LiteralPath (Join-Path $Cwd '.git')) }
    $pkgPath = Join-Path $Cwd 'package.json'
    if ([System.IO.File]::Exists($pkgPath)) {
        try {
            $pkg = Parse-Json (Read-Utf8 $pkgPath)
            if ($null -eq $pkg -or $pkg -isnot [pscustomobject]) { throw 'objet attendu' }
            foreach ($key in @('name', 'type')) {
                if ($null -ne $pkg.$key -and $pkg.$key -isnot [string]) { throw "$key doit être une chaîne" }
            }
            foreach ($key in @('dependencies', 'devDependencies', 'scripts')) {
                if ($null -ne $pkg.$key -and $pkg.$key -isnot [pscustomobject]) { throw "$key doit être un objet" }
            }
            if ($pkg.name -is [string]) { $result.projectName = $pkg.name }
            $type = Default-Value $pkg.type 'CommonJS'
            $result.stack.Add("Node.js ($type)")
            foreach ($dep in @('typescript','express','react','n8n')) {
                $value = if ($null -ne $pkg.devDependencies -and $null -ne $pkg.devDependencies.PSObject.Properties[$dep]) { $pkg.devDependencies.$dep } else { $pkg.dependencies.$dep }
                if ($value) {
                    $result.stack.Add(@{ typescript='TypeScript'; express='Express'; react='React'; n8n='n8n' }[$dep])
                }
            }
            if ($null -ne $pkg.scripts) { foreach ($p in $pkg.scripts.PSObject.Properties) { $result.scripts.Add("npm run $($p.Name)") } }
        } catch { Out-Line "Attention : package.json non détecté (invalide ou illisible)." }
    }
    if (Test-Path -LiteralPath (Join-Path $Cwd 'requirements.txt')) { $result.stack.Add('Python') }
    foreach ($item in @(@('docker-compose.yml','Docker Compose'), @('Dockerfile','Dockerfile'))) {
        if (Test-Path -LiteralPath (Join-Path $Cwd $item[0])) { $result.infra.Add($item[1]) }
    }
    return $result
}
function Render-Initial($Step, $Meta, $Detected, [string]$Project) {
    switch ($Step.Template) {
        'architecture' {
            $db = Ask 'Base de données utilisée (ex: PostgreSQL) : '
            $infra = Ask 'Précisions hébergement/infra (ex: VPS Linux) : '
            if ($infra) { $Detected.infra.Add($infra) }
            $test = Ask 'Commande de test principale (ex: npm test) : '
            if ($test) { $Detected.scripts.Insert(0, $test) }
            $forbidden = Ask 'Fichiers "No-Touch" (ex: .env, migrations/) : '
            $stackText = if ($Detected.stack.Count) { ($Detected.stack | ForEach-Object { "- $_" }) -join "`n" } else { '- À définir' }
            $infraText = if ($Detected.infra.Count) { ($Detected.infra | ForEach-Object { "- $_" }) -join "`n" } else { '- Exécution locale' }
            $dbText = if ($db) { "- Base de données : $db" } else { '' }
            $forbiddenText = if ($forbidden) { ($forbidden.Split(',') | ForEach-Object { '- ' + $_.Trim() }) -join "`n" } else { '- Fichiers de configuration racine.' }
            $cmdText = if ($Detected.scripts.Count) { ($Detected.scripts | ForEach-Object { '- `' + $_ + '`' }) -join "`n" } else { '- `npm test`' }
            return Render 'architecture' @{ STACK=$stackText; DB=$dbText; INFRA=$infraText; FORBIDDEN=$forbiddenText; COMMANDS=$cmdText }
        }
        'product' {
            $concept = Ask 'Pitch du produit en 1 phrase : '
            $inputs = Ask "Canaux d'entrée (ex: API REST, Webhooks) : "
            $outputs = Ask 'Canaux de sortie (ex: BDD, Emails) : '
            $lexique = Ask 'Termes / Acronymes métier clés (ex: AAL: Attestation) : '
            $rules = Ask 'Règles métier immuables (ex: Pas de suppression BDD) : '
            $lex = if ($lexique) { ($lexique.Split(',') | ForEach-Object { '- ' + $_.Trim() }) -join "`n" } else { '- [À définir] : ...' }
            $business = if ($rules) { ($rules.Split(',') | ForEach-Object { '- **Règle :** ' + $_.Trim() }) -join "`n" } else { '- **Validation :** Toute donnée entrante doit être validée.' }
            return Render 'product' @{ CONCEPT=(Default-Value $concept 'Application métier'); INPUTS=(Default-Value $inputs 'API / Saisie utilisateur'); OUTPUTS=(Default-Value $outputs 'Base de données / Réponses HTTP'); LEXIQUE=$lex; RULES=$business }
        }
        'decisions' {
            $answer = Ask "Une décision d'architecture stratégique : "
            $line = if ($answer) { '- **[ADR-001 - ' + (Get-Date -Format 'dd/MM/yyyy') + "] Choix :** $answer" } else { '- **[ADR-001] Initialisation :** Adoption du socle .context/ et .skills/.' }
            return Render 'decisions' @{ DECISION=$line }
        }
        'rules' {
            $answer = Ask 'Piège technique récurrent connu (optionnel) : '
            $line = if ($answer) { '- **[' + (Get-Date -Format 'dd/MM/yyyy') + "] Initialisation :** $answer" } else { '- Aucun piège répertorié pour le moment.' }
            return Render 'rules' @{ TRAP=$line }
        }
        'backlog' { return Render 'backlog' @{ PROJECTNAME=$Project } }
        'feasibility' { Set-Property $Meta.config 'maxLoops' (Default-Value (Ask "Nb max d'aller-retours IA avant décision humaine (ex: 2) : ") '2') }
        'process' {
            Set-Property $Meta.config 'maxFiles' (Default-Value (Ask 'Nb max de fichiers modifiés par ticket (Défaut: 3) : ') '3')
            Set-Property $Meta.config 'commitFormat' (Default-Value (Ask 'Format des commits (ex: Conventional Commits) : ') 'Conventional Commits')
        }
        'claude' {
            Set-Property $Meta.config 'language' (Default-Value (Ask "Langue de travail de l'assistant (Défaut: Français) : ") 'Français')
            Set-Property $Meta.config 'strictness' (Ask 'Interdictions spécifiques (ex: 0 push main) : ')
        }
    }
    if ($Step.Method) { return Render-Method $Step $Meta.config $Project }
    return Render $Step.Template
}
function Invoke-Init([string]$Cwd) {
    $detected = Get-Detected $Cwd
    $project = Default-Value $detected.projectName ([IO.Path]::GetFileName($Cwd.TrimEnd('\','/')))
    $metaPath = Join-Path $Cwd '.context\.ia.json'
    $meta = Load-Meta $metaPath
    foreach ($step in $script:Registry | Where-Object { $_.Method }) { $null = Find-EntryKey $meta.files $step.Path }
    Set-Property $meta 'projectName' $project
    Out-Line "`n=== Initialisation de l'écosystème IA (.context/ & .skills/) pour : $project ===`n"
    foreach ($step in $script:Registry) {
        $file = Join-Path $Cwd $step.Path
        $dir = [IO.Path]::GetDirectoryName($file)
        [IO.Directory]::CreateDirectory($dir) | Out-Null
        if (Test-Path -LiteralPath $file) {
            if ((Ask "Le fichier $($step.Path) existe déjà. Écraser ? (o/N) : ").ToLowerInvariant() -cne 'o') { Out-Line "-> $($step.Path) ignoré.`n"; continue }
        }
        Out-Line "`n--- Configuration de $($step.Path) ---"
        $content = Render-Initial $step $meta $detected $project
        Write-Utf8 $file $content
        if ($step.Method) {
            $key = Find-EntryKey $meta.files $step.Path
            $hash = Get-Hash $content
            Set-Entry $meta $key $hash $hash
        }
        Out-Line "✔ $($step.Path) généré."
    }
    Save-Meta $metaPath $meta
    Register-Repository $Cwd
    if (Test-Path -LiteralPath (Join-Path $Cwd 'CLAUDE.md')) { Out-Line 'Attention : CLAUDE.md existant conservé ; il peut rester chargé automatiquement. Vérifiez-le manuellement.' }
    Out-Line "`n✅ Architecture générée avec succès. Tapez `"ia help`" pour voir l'antisèche."
}
function Invoke-Update([string]$Cwd, [bool]$Adopt) {
    if (-not [IO.Directory]::Exists((Join-Path $Cwd '.context'))) { throw 'Aucun dossier .context/ ici : lancez "ia init" d''abord.' }
    $metaPath = Join-Path $Cwd '.context\.ia.json'
    $legacy = -not [IO.File]::Exists($metaPath)
    $meta = Load-Meta $metaPath
    $project = Default-Value $meta.projectName ([IO.Path]::GetFileName($Cwd.TrimEnd('\','/')))
    $steps = @($script:Registry | Where-Object { $_.Method })
    $oldKey = Find-EntryKey $meta.files 'CLAUDE.md'
    $oldEntry = $meta.files.PSObject.Properties[$oldKey]
    $oldFile = Join-Path $Cwd 'CLAUDE.md'
    $archive = Join-Path $Cwd '.context\CLAUDE.md.legacy'
    if ($null -ne $oldEntry -and (Test-Path -LiteralPath "$oldFile.new")) {
        throw 'CLAUDE.md.new existe encore : fusionnez-le avant la migration.'
    }
    $moveOld = $null -ne $oldEntry -and (Test-Path -LiteralPath $oldFile)
    if ($moveOld) {
        if ($Adopt) { throw 'Migrez d''abord CLAUDE.md avec ia update avant --adopt.' }
        $item = Get-Item -LiteralPath $oldFile -Force
        if ($item.PSIsContainer -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) { throw 'CLAUDE.md illisible ou lien : migration manuelle requise.' }
        if (Test-Path -LiteralPath $archive) { throw '.context/CLAUDE.md.legacy existe déjà : migration manuelle requise.' }
    } elseif (Test-Path -LiteralPath $oldFile) {
        Out-Line 'Attention : CLAUDE.md non identifié conservé ; il peut rester chargé automatiquement. Vérifiez-le manuellement.'
    }
    foreach ($step in ($steps + @(@{ Path = 'CLAUDE.md' }))) {
        $key = Find-EntryKey $meta.files $step.Path
        $entry = $meta.files.$key
        if ($null -ne $entry -and $entry -isnot [pscustomobject]) { throw ".ia.json : entrée invalide pour $key." }
        if ($null -ne $entry) {
            foreach ($field in @('file', 'render')) {
                if ($null -ne $entry.$field -and $entry.$field -isnot [string]) { throw ".ia.json : $key.$field doit être une chaîne ou null." }
            }
        }
        if ($Adopt -and (Test-Path -LiteralPath ((Join-Path $Cwd $step.Path) + '.new'))) {
            throw "$($step.Path).new existe encore : fusionnez d'abord (Cas 0.3)."
        }
    }
    if ($moveOld) {
        [IO.File]::Move($oldFile, $archive)
        Out-Line '! Ancien CLAUDE.md conservé dans .context/CLAUDE.md.legacy : reportez manuellement ses personnalisations dans .context/PROJET.md ou l''agent.'
    }
    if ($null -ne $oldEntry) { $meta.files.PSObject.Properties.Remove($oldKey) }
    $merges = 0
    foreach ($step in $steps) {
        $rel = $step.Path
        $file = Join-Path $Cwd $rel
        $key = Find-EntryKey $meta.files $rel
        $entry = $meta.files.$key
        $next = Render-Method $step $meta.config $project
        $nh = Get-Hash $next
        $exists = [IO.File]::Exists($file)
        $current = if ($exists) { Read-Utf8 $file } else { $null }
        if ($Adopt) {
            if ($exists) { Set-Entry $meta $key (Get-Hash $current) $nh; Out-Line "✔ $rel adopté." }
            continue
        }
        if (Test-Path -LiteralPath "$file.new") {
            $merges++
            Out-Line "! $rel.new en attente de fusion (préservé)."
            continue
        }
        if (-not $exists) {
            [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($file)) | Out-Null
            Write-Utf8 $file $next
            Set-Entry $meta $key $nh $nh
            Out-Line "+ $rel créé."
        } elseif ((Get-Hash $current) -ceq $nh) {
            Set-Entry $meta $key $nh $nh
            Out-Line "= $rel à jour."
        } elseif ($null -ne $entry -and $entry.file -ceq (Get-Hash $current)) {
            Write-Utf8 $file $next
            Set-Entry $meta $key $nh $nh
            Out-Line "↑ $rel mis à jour."
        } elseif ($null -ne $entry -and $entry.render -ceq $nh) {
            Out-Line "= $rel personnalisé, aucune nouveauté de méthode."
        } else {
            Write-Utf8 "$file.new" $next
            $oldHash = if ($null -ne $entry) { $entry.file } else { $null }
            Set-Entry $meta $key $oldHash $nh
            $merges++
            Out-Line "! $rel personnalisé : nouvelle version dans $rel.new"
        }
    }
    if ($legacy) { Out-Line "`nProjet sans .ia.json : réponses de configuration inconnues, valeurs par défaut dans les .new. Le Cas 0.3 conserve celles de vos fichiers." }
    if (-not $Adopt) {
        $projet = Join-Path $Cwd '.context\PROJET.md'
        if (-not (Test-Path -LiteralPath $projet)) { Write-Utf8 $projet (Render 'projet'); Out-Line '+ .context\PROJET.md créé (vos règles propres au projet vont ici).' }
    }
    Save-Meta $metaPath $meta
    Register-Repository $Cwd
    if ($Adopt) { Out-Line "`n✅ Fichiers de méthode adoptés : les prochaines mises à jour seront automatiques."; return }
    if ($merges) { Out-Line "`n$merges fichier(s) à fusionner. Dans votre IA : `"Charge .skills/skill-update/SKILL.md et fusionne les .new`" (ensuite, `"Exécute le Cas 0.3`" suffira)." }
    else { Out-Line "`n✅ Méthode à jour." }
    if (Test-Path -LiteralPath (Join-Path $Cwd '.context\RULES.md')) { Out-Line 'Ancien .context/RULES.md conservé : demandez à l''agent sa migration guidée vers .context/RULES/ après fusion des éventuels .new.' }
    Out-Line 'Pensez à commiter .context/.ia.json (il mémorise la configuration et l''état des fichiers de méthode).'
}
function Invoke-UpdateAll([string[]]$Arguments) {
    $dryRun = $false
    $roots = New-Object 'System.Collections.Generic.List[string]'
    for ($i = 0; $i -lt $Arguments.Count; $i++) {
        switch -CaseSensitive ($Arguments[$i]) {
            '--dry-run' { $dryRun = $true }
            '--scan' {
                if ($i + 1 -ge $Arguments.Count) { throw '--scan exige un dossier.' }
                $i++
                $roots.Add((Get-CanonicalDirectory $Arguments[$i]))
            }
            default { throw "Option inconnue pour update-all : $($Arguments[$i])" }
        }
    }

    $candidates = New-Object 'System.Collections.Generic.List[string]'
    foreach ($repository in (Read-RepositoryRegistry)) { $candidates.Add($repository) }
    $scanErrors = 0
    foreach ($root in $roots) {
        $pending = New-Object 'System.Collections.Generic.Stack[string]'
        $pending.Push($root)
        while ($pending.Count) {
            $directory = $pending.Pop()
            $context = Join-Path $directory '.context'
            $metadataPath = Join-Path $context '.ia.json'
            if ([IO.Directory]::Exists($context)) {
                $contextItem = Get-Item -LiteralPath $context -Force -ErrorAction SilentlyContinue
                $metadataItem = Get-Item -LiteralPath $metadataPath -Force -ErrorAction SilentlyContinue
                if ($null -ne $contextItem -and -not ($contextItem.Attributes -band [IO.FileAttributes]::ReparsePoint) -and
                    $null -ne $metadataItem -and -not ($metadataItem.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
                    $candidates.Add((Get-CanonicalDirectory $directory))
                }
            }
            try { $children = Get-ChildItem -LiteralPath $directory -Directory -Force -ErrorAction Stop }
            catch {
                Out-Line "Attention : recherche impossible dans $directory : $($_.Exception.Message)"
                $scanErrors++
                continue
            }
            foreach ($child in $children) {
                if ($child.Name -in @('.git', 'node_modules', '.venv', 'vendor', 'bin', 'obj')) { continue }
                if ($child.Attributes -band [IO.FileAttributes]::ReparsePoint) { continue }
                $pending.Push($child.FullName)
            }
        }
    }

    $repositories = New-Object 'System.Collections.Generic.List[string]'
    $stale = New-Object 'System.Collections.Generic.List[string]'
    $seen = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    foreach ($repository in $candidates) {
        $hasMetadata = [IO.Directory]::Exists($repository) -and [IO.File]::Exists((Join-Path $repository '.context\.ia.json'))
        if (-not $hasMetadata) {
            $stale.Add($repository)
            continue
        }
        $full = Get-CanonicalDirectory $repository
        if ($seen.Add($full)) { $repositories.Add($full) }
    }
    if (-not $dryRun) { Write-RepositoryRegistry ([string[]]$repositories.ToArray()) }
    Out-Line "=== Mise à jour groupée : $($repositories.Count) dépôt(s) ==="
    $updated = 0
    $failures = New-Object 'System.Collections.Generic.List[string]'
    $actions = New-Object 'System.Collections.Generic.List[string]'
    foreach ($repository in $repositories) {
        if ($dryRun) { Out-Line "Aperçu : $repository"; continue }
        Out-Line "`n--- $repository ---"
        $hadClaude = [IO.File]::Exists((Join-Path $repository 'CLAUDE.md'))
        $hadLegacyArchive = [IO.File]::Exists((Join-Path $repository '.context\CLAUDE.md.legacy'))
        try {
            Invoke-Update $repository $false
            $updated++
        } catch {
            $failures.Add("$repository : $($_.Exception.Message)")
        }
        $pendingMerges = New-Object 'System.Collections.Generic.List[string]'
        foreach ($step in ($script:Registry | Where-Object { $_.Method })) {
            $newPath = Join-Path $repository ($step.Path + '.new')
            if ([IO.File]::Exists($newPath)) { $pendingMerges.Add("$($step.Path).new") }
        }
        if ([IO.File]::Exists((Join-Path $repository 'CLAUDE.md.new'))) { $pendingMerges.Add('CLAUDE.md.new') }
        $repositoryActions = New-Object 'System.Collections.Generic.List[string]'
        if ($pendingMerges.Count) {
            $mergeDetails = $pendingMerges -join ', '
            $repositoryActions.Add(".new à fusionner : $mergeDetails")
        }
        if ([IO.File]::Exists((Join-Path $repository '.context\RULES.md'))) {
            $repositoryActions.Add('migration manuelle de .context\RULES.md')
        }
        if ($hadClaude) {
            $repositoryActions.Add('vérifier CLAUDE.md conservé')
        } elseif (-not $hadLegacyArchive -and [IO.File]::Exists((Join-Path $repository '.context\CLAUDE.md.legacy'))) {
            $repositoryActions.Add('vérifier les personnalisations de .context\CLAUDE.md.legacy')
        }
        if ($repositoryActions.Count) {
            $actionDetails = $repositoryActions -join '; '
            $actions.Add("$repository : $actionDetails")
        }
    }
    $actionCount = $actions.Count + $failures.Count
    Out-Line "`nBilan : $updated mis à jour, $actionCount avec action humaine/échec, $scanErrors erreur(s) de recherche, $($stale.Count) chemin(s) périmé(s)."
    if ($actions.Count) {
        Out-Line 'Actions humaines requises :'
        foreach ($action in $actions) { Out-Line "- $action" }
    }
    if ($failures.Count) {
        Out-Line 'Échecs à examiner :'
        foreach ($failure in $failures) { Out-Line "- $failure" }
    }
    if ($stale.Count) {
        Out-Line "Chemins introuvables ou non initialisés (retirés de l’index) :"
        foreach ($path in $stale) { Out-Line "- $path" }
    }
    if ($scanErrors -or $failures.Count -or $actions.Count) { throw 'La mise à jour groupée nécessite une intervention.' }
}
function Invoke-Clean([string]$Cwd) {
    $file = Join-Path $Cwd '.context\BACKLOG.md'
    $lines = (Read-Utf8 $file).Split([char]"`n")
    $kept = New-Object 'System.Collections.Generic.List[string]'
    $active = $false
    $count = 0
    foreach ($line in $lines) {
        if ($line.Trim().StartsWith('- [x]', [StringComparison]::Ordinal)) { $active = $true; $count++; continue }
        if ($active -and ($line.Trim().StartsWith('- [ ]', [StringComparison]::Ordinal) -or $line.StartsWith('## ', [StringComparison]::Ordinal))) { $active = $false }
        if (-not $active) { $kept.Add($line) }
    }
    Write-Utf8 $file ($kept -join "`n")
    Out-Line "✔ $count tâche(s) nettoyée(s) dans .context/BACKLOG.md."
}
function Invoke-Ia($Arguments) {
    $cwd = (Get-Location).ProviderPath
    $cmd = if ($Arguments.Count) { $Arguments[0] } else { '' }
    switch -CaseSensitive ($cmd) {
        'init' { Invoke-Init $cwd }
        'update' { Invoke-Update $cwd ($Arguments -ccontains '--adopt') }
        'update-all' {
            $tail = if ($Arguments.Count -gt 1) { [string[]]$Arguments[1..($Arguments.Count - 1)] } else { @() }
            Invoke-UpdateAll $tail
        }
        'clean' { Invoke-Clean $cwd }
        'help' { Out-Line (Render 'help') }
        default {
            Out-Line 'Usage : ia <commande>'
            Out-Line "`nCommandes disponibles :"
            Out-Line "  ia init   : Génère .context/, .skills/ et l'agent Copilot"
            Out-Line '  ia update : Met à jour la méthode (agent, PROCESS, skills) ; crée des .new si personnalisée'
            Out-Line '            (ia update --adopt : après la fusion du Cas 0.3, rend les mises à jour automatiques)'
            Out-Line '  ia update-all [--scan DIR] [--dry-run] : Met à jour les dépôts indexés ou découverts dans DIR'
            Out-Line '  ia clean  : Purge les tâches [x] dans .context/BACKLOG.md'
            Out-Line "  ia help   : Affiche l'antisèche des Cas d'usage (Cheat Sheet)"
        }
    }
}
