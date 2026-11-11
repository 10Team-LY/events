$root = (Resolve-Path "..\..").Path
Write-Host "Syncing to root: $root"

$null = New-Item -ItemType Directory -Force -Path (Join-Path $root ".agents\rules")
$null = New-Item -ItemType Directory -Force -Path (Join-Path $root ".agents\skills\solid-principles")
$null = New-Item -ItemType Directory -Force -Path (Join-Path $root "doc")

Copy-Item -Force -Path ".agents\rules\solid-principles.md" -Destination (Join-Path $root ".agents\rules\solid-principles.md")
Copy-Item -Force -Path ".agents\skills\solid-principles\SKILL.md" -Destination (Join-Path $root ".agents\skills\solid-principles\SKILL.md")
Copy-Item -Force -Path "doc\SOLID_PRINCIPLES.md" -Destination (Join-Path $root "doc\SOLID_PRINCIPLES.md")

$solidUpdate = @"

## SOLID Principles (Rule and Skill)
- Added `.agents/rules/solid-principles.md`
- Added `.agents/skills/solid-principles/SKILL.md`
- Added `doc/SOLID_PRINCIPLES.md`
- Integrated SOLID principles (SRP, OCP, LSP, ISP, DIP) into architecture and coding standards.
"@

$bpPath = Join-Path $root "blueprint.md"
if (Test-Path $bpPath) {
    Add-Content -Path $bpPath -Value $solidUpdate
} else {
    Copy-Item -Force -Path "blueprint.md" -Destination $bpPath
}

$pbpPath = Join-Path $root "doc\project-blueprint.md"
if (Test-Path $pbpPath) {
    Add-Content -Path $pbpPath -Value $solidUpdate
} else {
    Copy-Item -Force -Path "doc\project-blueprint.md" -Destination $pbpPath
}

Write-Host "SOLID sync to root completed successfully."
