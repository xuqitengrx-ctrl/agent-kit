<#
.SYNOPSIS
Syncs AGENTS.md and all portable skills from this repo into local agent harnesses on Windows.

.DESCRIPTION
- Creates/updates Windows directory junctions for every skill in ./skills/* under:
    ~/.agents/skills
    ~/.codex/skills
  Local-only skills in those directories are never modified or deleted.
  Broken junctions that previously pointed into this repo's ./skills/ directory are pruned automatically.
- Registers this repo's ./skills/ and ~/.agents/skills/ in skills.json for
  ~/.gemini/config/ and any ~/.t3/userdata/providers/antigravity/*/config/ profiles,
  ensures <profile>/config/skills junctions to ~/.gemini/config/skills (for
  Antigravity-local skills), and removes legacy child junctions to ./skills/ under
  ~/.gemini/config/skills (Antigravity skips child junctions inside skills/ on Windows).
- Copies ./AGENTS.md to ~/.agents/AGENTS.md, ~/.codex/AGENTS.md, ~/.gemini/AGENTS.md, and any existing
  ~/.t3/userdata/providers/antigravity/*/AGENTS.md profiles.
  If a target AGENTS.md already starts with a machine-local <!-- CODEGRAPH_START -->...<!-- CODEGRAPH_END -->
  block, that block is preserved above the synced AGENTS.md.
#>
[CmdletBinding(SupportsShouldProcess)]
param(
  [switch]$SkillsOnly,
  [switch]$AgentsOnly
)

$ErrorActionPreference = 'Stop'

$repoRoot = (Resolve-Path (Split-Path -Parent $PSScriptRoot)).Path
$skillsSrcRoot = Join-Path $repoRoot 'skills'
$agentsSrcFile = Join-Path $repoRoot 'AGENTS.md'

if (-not (Test-Path -LiteralPath $skillsSrcRoot)) { throw "Missing skills directory: $skillsSrcRoot" }
if (-not (Test-Path -LiteralPath $agentsSrcFile)) { throw "Missing AGENTS.md: $agentsSrcFile" }

function Normalize-Path([string]$Path) {
  return [System.IO.Path]::GetFullPath($Path).TrimEnd('\', '/')
}

function Remove-LinkOnly([string]$Path) {
  $item = Get-Item -LiteralPath $Path -Force
  if (-not $item.LinkType) {
    throw "Refusing to unlink non-link path: $Path"
  }
  [System.IO.Directory]::Delete($Path)
}

function Ensure-SkillJunction([string]$LinkPath, [string]$TargetPath) {
  $normLink = Normalize-Path $LinkPath
  $normTarget = Normalize-Path $TargetPath
  if ($normLink -ieq $normTarget) { return 'skipped' }

  $existing = Get-Item -LiteralPath $LinkPath -Force -ErrorAction SilentlyContinue
  if ($null -ne $existing) {
    if ($existing.LinkType -eq 'Junction') {
      $currentTarget = ($existing.Target | Select-Object -First 1)
      if ($currentTarget -and ((Normalize-Path $currentTarget) -ieq $normTarget) -and (Test-Path -LiteralPath $LinkPath)) {
        return 'unchanged'
      }
      if ($PSCmdlet.ShouldProcess($LinkPath, "Repoint junction -> $TargetPath")) {
        Remove-LinkOnly $LinkPath
      }
    } elseif ($existing.LinkType) {
      if ($PSCmdlet.ShouldProcess($LinkPath, "Replace link -> $TargetPath")) {
        Remove-LinkOnly $LinkPath
      }
    } else {
      if ($PSCmdlet.ShouldProcess($LinkPath, "Replace directory with junction -> $TargetPath")) {
        Remove-Item -LiteralPath $LinkPath -Recurse -Force
      }
    }
  }

  if ($PSCmdlet.ShouldProcess($LinkPath, "Create junction -> $TargetPath")) {
    $null = New-Item -ItemType Junction -Path $LinkPath -Target $TargetPath
  }
  return 'linked'
}

function Prune-StaleRepoJunctions([string]$RootDir, [string]$RepoSkillsDir, [switch]$IncludeValid) {
  if (-not (Test-Path -LiteralPath $RootDir)) { return 0 }
  $prefix = (Normalize-Path $RepoSkillsDir) + '\'
  $pruned = 0
  foreach ($item in (Get-ChildItem -LiteralPath $RootDir -Directory -Force -ErrorAction SilentlyContinue)) {
    if ($item.LinkType -ne 'Junction') { continue }
    $target = ($item.Target | Select-Object -First 1)
    if (-not $target) { continue }
    $normTarget = Normalize-Path $target
    if ($normTarget.StartsWith($prefix, [System.StringComparison]::OrdinalIgnoreCase) -and ($IncludeValid -or -not (Test-Path -LiteralPath $normTarget))) {
      if ($PSCmdlet.ShouldProcess($item.FullName, "Remove junction -> $normTarget")) {
        Remove-LinkOnly $item.FullName
        $pruned++
      }
    }
  }
  return $pruned
}

function Ensure-ProfileSkillsJunction([string]$ProfileConfigDir, [string]$GlobalSkillsDir) {
  $linkPath = Join-Path $ProfileConfigDir 'skills'
  $normTarget = Normalize-Path $GlobalSkillsDir
  $existing = Get-Item -LiteralPath $linkPath -Force -ErrorAction SilentlyContinue
  if ($null -ne $existing) {
    if ($existing.LinkType -eq 'Junction') {
      $currentTarget = ($existing.Target | Select-Object -First 1)
      if ($currentTarget -and ((Normalize-Path $currentTarget) -ieq $normTarget) -and (Test-Path -LiteralPath $linkPath)) {
        return 'unchanged'
      }
      if ($PSCmdlet.ShouldProcess($linkPath, "Repoint junction -> $GlobalSkillsDir")) {
        Remove-LinkOnly $linkPath
      }
    } else {
      return 'unchanged'
    }
  }

  if (-not (Test-Path -LiteralPath $ProfileConfigDir)) {
    if ($PSCmdlet.ShouldProcess($ProfileConfigDir, 'Create directory')) {
      New-Item -ItemType Directory -Path $ProfileConfigDir -Force | Out-Null
    }
  }
  if (-not (Test-Path -LiteralPath $GlobalSkillsDir)) {
    if ($PSCmdlet.ShouldProcess($GlobalSkillsDir, 'Create directory')) {
      New-Item -ItemType Directory -Path $GlobalSkillsDir -Force | Out-Null
    }
  }
  if ($PSCmdlet.ShouldProcess($linkPath, "Create junction -> $GlobalSkillsDir")) {
    $null = New-Item -ItemType Junction -Path $linkPath -Target $GlobalSkillsDir
  }
  return 'linked'
}

function Sync-AntigravitySkillsConfig([string]$ConfigDir, [string[]]$RequiredPaths) {
  $configPath = Join-Path $ConfigDir 'skills.json'
  if (-not (Test-Path -LiteralPath $ConfigDir)) {
    if ($PSCmdlet.ShouldProcess($ConfigDir, 'Create directory')) {
      New-Item -ItemType Directory -Path $ConfigDir -Force | Out-Null
    }
  }

  $doc = [ordered]@{}
  $entries = [System.Collections.Generic.List[object]]::new()
  if (Test-Path -LiteralPath $configPath) {
    $parsed = Get-Content -LiteralPath $configPath -Raw | ConvertFrom-Json
    if ($null -ne $parsed) {
      foreach ($prop in $parsed.PSObject.Properties) {
        if ($prop.Name -eq 'entries') { continue }
        $doc[$prop.Name] = $prop.Value
      }
      if ($null -ne $parsed.entries) {
        foreach ($entry in @($parsed.entries)) {
          $entries.Add($entry)
        }
      }
    }
  }

  $knownPaths = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
  foreach ($entry in $entries) {
    if ($entry -and $entry.path) {
      $null = $knownPaths.Add((Normalize-Path ([string]$entry.path)))
    }
  }

  $added = $false
  foreach ($reqPath in $RequiredPaths) {
    $normReq = Normalize-Path $reqPath
    if (-not $knownPaths.Contains($normReq)) {
      $entries.Add([ordered]@{ path = $normReq })
      $null = $knownPaths.Add($normReq)
      $added = $true
    }
  }

  if (-not $added -and (Test-Path -LiteralPath $configPath)) {
    return 'unchanged'
  }

  $doc['entries'] = $entries.ToArray()
  $json = (($doc | ConvertTo-Json -Depth 10) -replace "`r`n", "`n").TrimEnd() + "`n"
  if (-not $PSCmdlet.ShouldProcess($configPath, 'Write skills.json')) { return 'skipped' }
  $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
  [System.IO.File]::WriteAllText($configPath, $json, $utf8NoBom)
  return 'updated'
}

function Sync-AgentsFile([string]$SourcePath, [string]$DestPath) {
  $destDir = Split-Path -Parent $DestPath
  if (-not (Test-Path -LiteralPath $destDir)) {
    if ($PSCmdlet.ShouldProcess($destDir, 'Create directory')) {
      New-Item -ItemType Directory -Path $destDir -Force | Out-Null
    }
  }

  $canonical = (Get-Content -LiteralPath $SourcePath -Raw) -replace "`r`n", "`n"
  $canonical = $canonical.TrimStart("`r", "`n")

  $desired = $canonical
  if (Test-Path -LiteralPath $DestPath) {
    $existing = (Get-Content -LiteralPath $DestPath -Raw) -replace "`r`n", "`n"
    $m = [regex]::Match($existing, '(?s)<!--\s*CODEGRAPH_START\s*-->.*?<!--\s*CODEGRAPH_END\s*-->')
    if ($m.Success) {
      $desired = $m.Value.TrimEnd() + "`n`n" + $canonical
    }
    if ($existing -eq $desired) {
      return 'unchanged'
    }
  }

  if ($PSCmdlet.ShouldProcess($DestPath, "Write AGENTS.md from $SourcePath")) {
    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($DestPath, $desired, $utf8NoBom)
  }
  return 'updated'
}

if (-not $AgentsOnly) {
  $skillDirs = Get-ChildItem -LiteralPath $skillsSrcRoot -Directory | Where-Object {
    Test-Path -LiteralPath (Join-Path $_.FullName 'SKILL.md')
  } | Sort-Object Name

  $targetRoots = @(
    (Join-Path $HOME '.agents\skills'),
    (Join-Path $HOME '.codex\skills')
  )

  foreach ($root in $targetRoots) {
    if (-not (Test-Path -LiteralPath $root)) {
      if ($PSCmdlet.ShouldProcess($root, 'Create skills directory')) {
        New-Item -ItemType Directory -Path $root -Force | Out-Null
      }
    }

    $linked = 0
    $unchanged = 0
    foreach ($skill in $skillDirs) {
      $res = Ensure-SkillJunction (Join-Path $root $skill.Name) $skill.FullName
      if ($res -eq 'linked') { $linked++ } elseif ($res -eq 'unchanged') { $unchanged++ }
    }
    $pruned = Prune-StaleRepoJunctions $root $skillsSrcRoot
    Write-Host ("Skills -> {0}: {1} linked, {2} unchanged, {3} pruned (total repo skills: {4})" -f $root, $linked, $unchanged, $pruned, $skillDirs.Count)
  }

  $geminiSkillsDir = Join-Path $HOME '.gemini\config\skills'
  $requiredSkillEntries = @(
    (Normalize-Path $skillsSrcRoot),
    (Normalize-Path (Join-Path $HOME '.agents\skills'))
  )
  $globalConfig = Join-Path $HOME '.gemini\config'
  $configs = @($globalConfig)
  $t3AgRoot = Join-Path $HOME '.t3\userdata\providers\antigravity'
  if (Test-Path -LiteralPath $t3AgRoot) {
    $configs += foreach ($profile in (Get-ChildItem -LiteralPath $t3AgRoot -Directory)) {
      Join-Path $profile.FullName 'config'
    }
  }

  foreach ($cfgDir in $configs) {
    $cfgState = Sync-AntigravitySkillsConfig $cfgDir $requiredSkillEntries
    Write-Host ("skills.json -> {0}: {1}" -f (Join-Path $cfgDir 'skills.json'), $cfgState)
    if ($cfgState -eq 'skipped') { return }
  }

  foreach ($cfgDir in $configs) {
    if ($cfgDir -eq $globalConfig) { continue }
    $jState = Ensure-ProfileSkillsJunction $cfgDir $geminiSkillsDir
    Write-Host ("Profile skills -> {0}: {1}" -f (Join-Path $cfgDir 'skills'), $jState)
  }
  $legacyPruned = Prune-StaleRepoJunctions $geminiSkillsDir $skillsSrcRoot -IncludeValid
  if ($legacyPruned -gt 0) {
    Write-Host ("Legacy junctions removed -> {0}: {1}" -f $geminiSkillsDir, $legacyPruned)
  }
}

if (-not $SkillsOnly) {
  $agentTargets = [System.Collections.Generic.List[string]]::new()
  $agentTargets.Add((Join-Path $HOME '.agents\AGENTS.md'))
  $agentTargets.Add((Join-Path $HOME '.codex\AGENTS.md'))
  $agentTargets.Add((Join-Path $HOME '.gemini\AGENTS.md'))

  $t3AgRoot = Join-Path $HOME '.t3\userdata\providers\antigravity'
  if (Test-Path -LiteralPath $t3AgRoot) {
    foreach ($profile in (Get-ChildItem -LiteralPath $t3AgRoot -Directory -ErrorAction SilentlyContinue)) {
      $agentTargets.Add((Join-Path $profile.FullName 'AGENTS.md'))
    }
  }

  foreach ($dest in $agentTargets) {
    $state = Sync-AgentsFile $agentsSrcFile $dest
    Write-Host ("AGENTS.md -> {0}: {1}" -f $dest, $state)
  }
}

if (-not $SkillsOnly -and -not $AgentsOnly -and (Test-Path -LiteralPath "$repoRoot/.git" -PathType Container)) {
  $hooksPath = git -C $repoRoot config --get core.hooksPath
  if ($LASTEXITCODE -gt 1) { throw 'Cannot read Git hooks configuration' }
  if ($LASTEXITCODE -eq 1) {
    $existing = Get-ChildItem -LiteralPath "$repoRoot/.git/hooks" -File -Force -ErrorAction SilentlyContinue |
      Where-Object { $_.Name -notlike '*.sample' }
    if ($existing) {
      Write-Warning 'Keeping existing Git hooks. Automatic rule sync was not enabled.'
    } elseif ($PSCmdlet.ShouldProcess($repoRoot, 'Enable automatic rule sync')) {
      git -C $repoRoot config --local core.hooksPath .githooks
      if ($LASTEXITCODE) { throw 'Cannot enable automatic rule sync' }
    }
  } elseif ($hooksPath -ne '.githooks') {
    Write-Warning 'Keeping custom core.hooksPath. Automatic rule sync was not enabled.'
  }
}

Write-Host 'Sync complete.'
