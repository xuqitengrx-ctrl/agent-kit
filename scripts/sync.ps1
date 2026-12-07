<#
.SYNOPSIS
Syncs AGENTS.md and all portable skills from this repo into local agent harnesses on Windows.

.DESCRIPTION
- Creates/updates Windows directory junctions for every skill in ./skills/* under:
    ~/.agents/skills
    ~/.claude/skills
    ~/.codex/skills
    ~/.gemini/config/skills
  Local-only skills in those directories are never modified or deleted.
  Broken junctions that previously pointed into this repo's ./skills/ directory are pruned automatically.
- Copies ./AGENTS.md to ~/.codex/AGENTS.md, ~/.gemini/AGENTS.md, and any existing
  ~/.t3/userdata/providers/antigravity/*/AGENTS.md profiles.
  If a target AGENTS.md already starts with a machine-local <!-- CODEGRAPH_START -->...<!-- CODEGRAPH_END -->
  block, that block is preserved above the synced AGENTS.md.
  ~/.claude/CLAUDE.md is left untouched.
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

function Prune-StaleRepoJunctions([string]$RootDir, [string]$RepoSkillsDir) {
  if (-not (Test-Path -LiteralPath $RootDir)) { return 0 }
  $prefix = (Normalize-Path $RepoSkillsDir) + '\'
  $pruned = 0
  foreach ($item in (Get-ChildItem -LiteralPath $RootDir -Directory -Force -ErrorAction SilentlyContinue)) {
    if ($item.LinkType -ne 'Junction') { continue }
    $target = ($item.Target | Select-Object -First 1)
    if (-not $target) { continue }
    $normTarget = Normalize-Path $target
    if ($normTarget.StartsWith($prefix, [System.StringComparison]::OrdinalIgnoreCase) -and -not (Test-Path -LiteralPath $normTarget)) {
      if ($PSCmdlet.ShouldProcess($item.FullName, "Remove stale junction -> $normTarget")) {
        Remove-LinkOnly $item.FullName
        $pruned++
      }
    }
  }
  return $pruned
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
    (Join-Path $HOME '.claude\skills'),
    (Join-Path $HOME '.codex\skills'),
    (Join-Path $HOME '.gemini\config\skills')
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
}

if (-not $SkillsOnly) {
  $agentTargets = [System.Collections.Generic.List[string]]::new()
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

Write-Host 'Sync complete.'
