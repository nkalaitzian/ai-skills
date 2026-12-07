#Requires -Version 5.1
<#
.SYNOPSIS
AI Skills installer for Windows PowerShell.

.DESCRIPTION
Installs AI skills into the AI tool you use. Ships with launch audits and
UI/UX patterns today; game design and more next. Mirrors install.sh, with the
same tools and destinations.

.EXAMPLE
.\install.ps1 -Tool claude

.EXAMPLE
.\install.ps1 -Tool cursor -Project C:\code\my-site

.EXAMPLE
.\install.ps1 -List

.EXAMPLE
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/nkalaitzian/ai-skills/main/install.ps1))) -Tool codex
#>
[CmdletBinding()]
param(
    [string]$Tool,
    [string]$Dir,
    [string]$Project = (Get-Location).Path,
    [string]$Skills,
    [switch]$DryRun,
    [switch]$List,
    [switch]$Help
)

$ErrorActionPreference = 'Stop'

$Repo    = 'nkalaitzian/ai-skills'
$Branch  = 'main'
$RawBase = "https://raw.githubusercontent.com/$Repo/$Branch"
$AllSkills = @('prelaunch-audit', 'legal-trust-audit', 'micro-interactions', 'form-ux', 'ux-flows', 'create-skill')
$script:TmpDir = $null
$ScriptRoot = if ($PSScriptRoot) { $PSScriptRoot } else { (Get-Location).Path }

function Show-Usage {
    @"
AI Skills installer (PowerShell)

Install AI skills into the tool you use to build websites, apps, and games.
Ships with launch audits and UI/UX patterns today; game design and more next.

Usage:
  .\install.ps1 -Tool <tool> [options]

Tools:
  claude      Claude Code (personal skills)          ~\.claude\skills\<skill>\SKILL.md
  codex       OpenAI Codex CLI (custom prompts)      ~\.codex\prompts\<skill>.md
  gemini      Gemini CLI (custom commands)           ~\.gemini\commands\<skill>.toml
  cursor      Cursor (project rules)                 .\.cursor\rules\<skill>.mdc
  windsurf    Windsurf (workflows)                   .\.windsurf\workflows\<skill>.md
  copilot     GitHub Copilot (project instructions)  .\.github\instructions\<skill>.instructions.md
  chatgpt     ChatGPT (paste-ready instructions)     .\ai-skills-prompts\<skill>.md
  deepseek    DeepSeek and other chat models         .\ai-skills-prompts\<skill>.md
  generic     Any LLM (system prompt)                .\ai-skills-prompts\<skill>.md
  orca        Orca bot skills                        .\skills\<skill>\SKILL.md
  all         Claude + Codex + Gemini + prompt files

Options:
  -Tool <tool>        Target tool (required unless -List).
  -Dir <path>         Override the destination directory.
  -Project <path>     Project root for Cursor/Windsurf/Copilot and prompts
                      (default: current directory).
  -Skills <names>     Comma-separated subset of skills (see -List).
  -DryRun             Print what would be written, change nothing.
  -List               List skills and tools.
  -Help               Show this help.

After installing: restart the tool (or reload its window) and ask it to
"run a prelaunch audit on this site" or "run a legal and trust audit".
"@
}

function Show-List {
    @"
Skills:
  prelaunch-audit    12 launch checks: 404, CTA, titles, meta description,
                     Open Graph, favicons, robots.txt, sitemap.xml, alt text,
                     loading states, privacy page, analytics.
  legal-trust-audit  20 legal/trust checks: policies, cookie consent, form
                     consents, data minimization, third-party SDKs, dark
                     patterns, hidden fees, fake reviews, claims, accessibility,
                     business details, minors, unsubscribe, asset licenses,
                     data deletion. Not legal advice.
  micro-interactions Motion and feedback: confirmation pulse, shared-element
                     expansion, icon crossfade, rubber-band edges, masked
                     reveals, focus staging, animation frequency, Fitts, Hick
                     and Doherty's laws.
  form-ux            Labels, errors that explain the fix, step progress,
                     selected states, explained disabled buttons, separated
                     destructive actions.
  ux-flows           Stable primary action, preserved scroll position, empty
                     states that teach, readable line length.
  create-skill       Video to skill: yt-dlp install and usage, captions vs.
                     whisper.cpp transcripts, distilling the method with
                     timestamps, registering a new or updated skill.

Tools:
  claude, codex, gemini, cursor, windsurf, copilot, chatgpt, deepseek,
  orca, generic, all

Examples:
  .\install.ps1 -Tool claude
  .\install.ps1 -Tool codex -Skills prelaunch-audit,form-ux
  .\install.ps1 -Tool cursor -Project ..\my-site
  .\install.ps1 -Tool all -DryRun
"@
}

function Ensure-Dir([string]$Path) {
    if ($Path -and -not (Test-Path -LiteralPath $Path)) {
        New-Item -ItemType Directory -Force -Path $Path | Out-Null
    }
}

function Get-SkillPath([string]$Skill) {
    $local = Join-Path (Join-Path (Join-Path $ScriptRoot 'skills') $Skill) 'SKILL.md'
    if (Test-Path -LiteralPath $local) {
        return $local
    }
    if (-not $script:TmpDir) {
        $script:TmpDir = Join-Path ([IO.Path]::GetTempPath()) ('ai-skills-' + [guid]::NewGuid().ToString('N'))
        Ensure-Dir $script:TmpDir
    }
    $out = Join-Path $script:TmpDir "$Skill.md"
    if (-not (Test-Path -LiteralPath $out)) {
        try {
            [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
            Invoke-WebRequest -UseBasicParsing -Uri "$RawBase/skills/$Skill/SKILL.md" -OutFile $out
        }
        catch {
            throw "could not download $Skill from $RawBase ($($_.Exception.Message))"
        }
    }
    return $out
}

function Get-SkillText([string]$Path) {
    return [IO.File]::ReadAllText($Path)
}

function Get-SkillBody([string]$Path) {
    $text = Get-SkillText $Path
    $body = $text -replace '(?s)^---\r?\n.*?\r?\n---\r?\n', ''
    if ($body -eq $text) {
        $body = $text
    }
    return $body.TrimStart("`r", "`n").TrimEnd() + "`n"
}

function Get-SkillDescription([string]$Path) {
    $text = Get-SkillText $Path
    $desc = 'Portable audit skill.'
    if ($text -match '(?m)^description:\s*(.+?)\s*$') {
        $desc = $Matches[1]
    }
    return $desc
}

function ConvertTo-TomlValue([string]$Value) {
    return $Value.Replace('\', '\\').Replace('"', '\"')
}

function ConvertTo-YamlValue([string]$Value) {
    return '"' + $Value.Replace('\', '\\').Replace('"', '\"') + '"'
}

function Write-Target {
    param(
        [string]$Path,
        [string]$Content
    )
    if ($DryRun) {
        Write-Host "  would write $Path"
        return
    }
    Ensure-Dir (Split-Path -Parent $Path)
    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($Path, $Content, $utf8NoBom)
    Write-Host "  wrote $Path"
}

function Install-SkillDir([string]$Base) {
    foreach ($skill in $selected) {
        $src = Get-SkillPath $skill
        if ($DryRun) {
            Write-Host "  would copy $src -> $(Join-Path (Join-Path $Base $skill) 'SKILL.md')"
        }
        else {
            $destDir = Join-Path $Base $skill
            Ensure-Dir $destDir
            Copy-Item -LiteralPath $src -Destination (Join-Path $destDir 'SKILL.md') -Force
            Write-Host "  wrote $(Join-Path $destDir 'SKILL.md')"
        }
    }
}

function Install-Codex([string]$Base) {
    foreach ($skill in $selected) {
        $src = Get-SkillPath $skill
        $desc = ConvertTo-YamlValue (Get-SkillDescription $src)
        $body = Get-SkillBody $src
        $content = "---`ndescription: $desc`n---`n`n$body"
        Write-Target -Path (Join-Path $Base "$skill.md") -Content $content
    }
}

function Install-Gemini([string]$Base) {
    foreach ($skill in $selected) {
        $src = Get-SkillPath $skill
        $desc = ConvertTo-TomlValue (Get-SkillDescription $src)
        $body = Get-SkillBody $src
        $content = "description = `"$desc`"`nprompt = '''`n$body`nUser request (may be empty): {{args}}`n'''`n"
        Write-Target -Path (Join-Path $Base "$skill.toml") -Content $content
    }
}

function Install-Cursor([string]$Base) {
    foreach ($skill in $selected) {
        $src = Get-SkillPath $skill
        $desc = ConvertTo-YamlValue (Get-SkillDescription $src)
        $body = Get-SkillBody $src
        $content = "---`ndescription: $desc`nalwaysApply: false`n---`n`n$body"
        Write-Target -Path (Join-Path $Base "$skill.mdc") -Content $content
    }
}

function Install-Windsurf([string]$Base) {
    foreach ($skill in $selected) {
        $src = Get-SkillPath $skill
        Write-Target -Path (Join-Path $Base "$skill.md") -Content (Get-SkillBody $src)
    }
}

function Install-Copilot([string]$Base) {
    foreach ($skill in $selected) {
        $src = Get-SkillPath $skill
        $body = Get-SkillBody $src
        $content = "---`napplyTo: `"**`"`n---`n`n$body"
        Write-Target -Path (Join-Path $Base "$skill.instructions.md") -Content $content
    }
}

function Install-Prompts([string]$Base, [string]$Label) {
    foreach ($skill in $selected) {
        $src = Get-SkillPath $skill
        $body = Get-SkillBody $src
        $content = $body + "`n<!-- Installed for $Label from https://github.com/$Repo -->`n"
        Write-Target -Path (Join-Path $Base "$skill.md") -Content $content
    }
}

if ($Help) {
    Show-Usage
    exit 0
}

if ($List) {
    Show-List
    exit 0
}

if (-not $Tool) {
    Show-Usage | Write-Host
    exit 1
}

$selected = $AllSkills
if ($Skills) {
    $selected = @($Skills.Split(',') | ForEach-Object { $_.Trim() } | Where-Object { $_ })
    foreach ($skill in $selected) {
        if ($AllSkills -notcontains $skill) {
            Write-Host "error: unknown skill: $skill (choose from: $($AllSkills -join ', '))"
            exit 1
        }
    }
}

try {
    Write-Host "AI skills -> $Tool"

    $homeDir = if ($HOME) { $HOME } else { $env:USERPROFILE }

    switch ($Tool.ToLowerInvariant()) {
        'claude' {
            $base = if ($Dir) { $Dir } else { Join-Path $homeDir '.claude\skills' }
            Install-SkillDir $base
            Write-Host 'Done. Restart Claude Code, then run /skills to confirm they are listed.'
        }
        'orca' {
            $base = if ($Dir) { $Dir } else { Join-Path (Get-Location).Path 'skills' }
            Install-SkillDir $base
            Write-Host 'Done. Orca loads skills from skills\<name>\SKILL.md in the bot home.'
        }
        'codex' {
            $base = if ($Dir) { $Dir } else { Join-Path $homeDir '.codex\prompts' }
            Install-Codex $base
            Write-Host 'Done. In Codex CLI, run /<skill-name> (for example /prelaunch-audit).'
        }
        'gemini' {
            $base = if ($Dir) { $Dir } else { Join-Path $homeDir '.gemini\commands' }
            Install-Gemini $base
            Write-Host 'Done. In Gemini CLI, run /<skill-name> (for example /prelaunch-audit).'
        }
        'cursor' {
            $base = if ($Dir) { $Dir } else { Join-Path $Project '.cursor\rules' }
            Install-Cursor $base
            Write-Host 'Done. Cursor picks the rules up from .cursor\rules; ask it to run the audit.'
        }
        'windsurf' {
            $base = if ($Dir) { $Dir } else { Join-Path $Project '.windsurf\workflows' }
            Install-Windsurf $base
            Write-Host 'Done. In Windsurf, run /<skill-name> (for example /prelaunch-audit).'
        }
        'copilot' {
            $base = if ($Dir) { $Dir } else { Join-Path $Project '.github\instructions' }
            Install-Copilot $base
            Write-Host 'Done. Copilot loads .github\instructions; ask it to run the audit.'
        }
        { $_ -in @('chatgpt', 'deepseek', 'generic') } {
            $base = if ($Dir) { $Dir } else { Join-Path $Project 'ai-skills-prompts' }
            Install-Prompts -Base $base -Label $Tool
            Write-Host 'Done. Open ai-skills-prompts\ and paste a file into the model''s instructions or system prompt.'
        }
        'all' {
            Install-SkillDir (Join-Path $homeDir '.claude\skills')
            Install-Codex (Join-Path $homeDir '.codex\prompts')
            Install-Gemini (Join-Path $homeDir '.gemini\commands')
            Install-Prompts -Base (Join-Path $Project 'ai-skills-prompts') -Label 'all models'
            Write-Host 'Done. Claude, Codex, Gemini and paste-ready prompts are installed.'
            Write-Host 'For Cursor/Windsurf/Copilot, run again with -Tool cursor|windsurf|copilot.'
        }
        default {
            Write-Host "error: unknown tool: $Tool (try -List)"
            exit 1
        }
    }

    if ($DryRun) {
        Write-Host '(dry run - nothing was written)'
    }
}
finally {
    if ($script:TmpDir -and (Test-Path -LiteralPath $script:TmpDir)) {
        Remove-Item -LiteralPath $script:TmpDir -Recurse -Force -ErrorAction SilentlyContinue
    }
}
