$ErrorActionPreference = 'Stop'
try {
    [Console]::InputEncoding = New-Object System.Text.UTF8Encoding($false)
    [Console]::OutputEncoding = New-Object System.Text.UTF8Encoding($false)
    $nativeCwd = [Environment]::CurrentDirectory
    $launchArgs = [Environment]::GetCommandLineArgs()
    $fileInvocation = $false
    for ($i = 1; $i -lt $launchArgs.Length - 1; $i++) {
        if ($launchArgs[$i] -match '^-(command|c|encodedcommand|enc)$') { break }
        if ($launchArgs[$i] -match '^-(file|f)$') {
            $candidate = $launchArgs[$i + 1]
            if (-not [IO.Path]::IsPathRooted($candidate)) { $candidate = Join-Path $nativeCwd $candidate }
            if ([string]::Equals([IO.Path]::GetFullPath($candidate), $PSCommandPath, [StringComparison]::OrdinalIgnoreCase)) { $fileInvocation = $true }
            break
        }
    }
    if ($fileInvocation) {
        if (-not [IO.Directory]::Exists($nativeCwd)) { throw "Répertoire de lancement inaccessible : $nativeCwd" }
        Set-Location -LiteralPath $nativeCwd -ErrorAction Stop
    } else {
        $location = Get-Location
        if ($location.Provider.Name -ne 'FileSystem') { throw 'Le répertoire courant doit appartenir au système de fichiers.' }
        if (($nativeCwd.Contains('[') -or $nativeCwd.Contains(']') -or
                [string]::Equals($location.ProviderPath, $PSHOME, [StringComparison]::OrdinalIgnoreCase)) -and
                -not [string]::Equals($location.ProviderPath, $nativeCwd, [StringComparison]::OrdinalIgnoreCase)) {
            throw "Répertoire courant ambigu ; lancez ia.cmd ou powershell.exe -File avec le chemin absolu de ia.ps1."
        }
    }
    . (Join-Path $PSScriptRoot 'windows\cli.ps1')
    Invoke-Ia $args
} catch {
    [Console]::Error.WriteLine("Erreur : $($_.Exception.Message)")
    exit 1
}
