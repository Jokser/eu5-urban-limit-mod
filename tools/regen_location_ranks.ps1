# Urban Limit Reworked - regenerate in_game/common/location_ranks/00_default.txt from the CURRENT vanilla file.
# Run after every game patch:  powershell -ExecutionPolicy Bypass -File tools\regen_location_ranks.ps1
# The vanilla file is copied as is; only the city and town `allow` blocks get our delta, inserted right after
# `modifier:cannot_upgrade_location = no`:
#   - the province cap (gate 1): custom_tooltip urban_tt_<rank>_gate1_cap + can_upgrade_to_<rank>_under_province_cap
#   - the geography rule: tools\snippets\allow_snippet_<rank>.txt (trigger_if chain on climate, one tooltip line per
#     climate - the rank-upgrade UI cannot show nested OR/AND).
#   - city only: vanilla `population >= 30` is replaced by 5,000 burghers (urb_location_burghers >= 5).
# Aborts without writing if an anchor is not found (vanilla changed - re-check the generator).
$ErrorActionPreference = 'Stop'
$tools = Split-Path -Parent $MyInvocation.MyCommand.Path
$mod   = Split-Path -Parent $tools
$game  = 'c:\Program Files (x86)\Steam\steamapps\common\Europa Universalis V\game'
$utf8bom = New-Object System.Text.UTF8Encoding($true)

$src = Join-Path $game 'in_game\common\location_ranks\00_default.txt'
$dst = Join-Path $mod  'in_game\common\location_ranks\00_default.txt'
$t = [IO.File]::ReadAllText($src)
foreach ($rk in @('city', 'town')) {
    $snip = [IO.File]::ReadAllText((Join-Path $tools "snippets\allow_snippet_$rk.txt")).Replace("`r`n", "`n")
    $ins  = "`t`tcustom_tooltip = {`n`t`t`ttext = urban_tt_${rk}_gate1_cap`n`t`t`tcan_upgrade_to_${rk}_under_province_cap = yes`n`t`t}`n" +
            "`t`t# Urban Limit Reworked: per-climate geography rule, one tooltip line for the location's climate`n" + $snip
    $rx = "(?s)(\n$rk = \{.*?\n\tallow = \{[^\n]*\n(?:(?!\n\t\}).)*?\t\tmodifier:cannot_upgrade_location = no\r?\n)"
    if ($t -notmatch $rx) { throw "anchor for '$rk' allow not found in vanilla - location_ranks NOT written; re-check the generator" }
    $t = ([regex]$rx).Replace($t, { param($m) $m.Groups[1].Value + $ins }, 1)
}
# City: 5,000 burghers instead of vanilla's total location population >= 30 (which counted peasants and laborers,
# so any populous rural district qualified). script_values/urban_limit_caps_values.txt: urb_location_burghers.
$rxC = "(?s)(\ncity = \{.*?\n\tallow = \{[^\n]*\n)(\t\tpopulation >= 30\r?\n)"
if ($t -notmatch $rxC) { throw "anchor 'population >= 30' in the city allow not found in vanilla - location_ranks NOT written; re-check the generator" }
$t = ([regex]$rxC).Replace($t, { param($m) $m.Groups[1].Value + "`t`t# Urban Limit Reworked: burghers, not total population (vanilla: population >= 30)`n`t`tcustom_tooltip = {`n`t`t`ttext = urban_tt_city_burghers`n`t`t`turb_location_burghers >= 5`n`t`t}`n" }, 1)
# Megalopolis (1.1.4): 25,000 burghers instead of vanilla's population >= 400; market center, capital and an
# independent owner stay as in vanilla. Rare on purpose: in a 1700 test save only Naples and Venice in Europe.
$rxM = "(?s)(\nmegalopolis = \{.*?\n\tallow = \{[^\n]*\n)(\t\tpopulation >= 400(?:\.0+)?\r?\n)"
if ($t -notmatch $rxM) { throw "anchor 'population >= 400' in the megalopolis allow not found in vanilla - location_ranks NOT written; re-check the generator" }
$t = ([regex]$rxM).Replace($t, { param($m) $m.Groups[1].Value + "`t`t# Urban Limit Reworked: burghers, not total population (vanilla: population >= 400)`n`t`tcustom_tooltip = {`n`t`t`ttext = urban_tt_megalopolis_burghers`n`t`t`turb_location_burghers >= 25`n`t`t}`n" }, 1)
# Town (1.2): no free +5% max control from the rank - it comes from the early council hall now
# (building_types/urb_council_hall.txt; every starting town gets one through town_setups, below). Takes away the
# AI's "town for control" incentive that spammed burgher-less towns.
$rxT = "(?s)(\ntown = \{.*?\n\trank_modifier = \{.*?\n)(\t\tlocal_max_control = 0\.05[^\n]*\n)"
if ($t -notmatch $rxT) { throw "anchor 'local_max_control = 0.05' in the town rank_modifier not found in vanilla - location_ranks NOT written; re-check the generator" }
$t = ([regex]$rxT).Replace($t, { param($m) $m.Groups[1].Value + "`t`t# Urban Limit Reworked: local_max_control = 0.05 removed - it comes from the early council hall`n" }, 1)
# Town setups (1.2): every starting town / city template also places an early council hall, so the start keeps the
# +5% control the rank used to give - present from the first day (an on_game_start construct_building finished only
# after the start and left control to catch up). Written to in_game/common/town_setups/00_default.txt (same path).
$tsSrc = Join-Path $game 'in_game\common\town_setups\00_default.txt'
$tsDst = Join-Path $mod  'in_game\common\town_setups\00_default.txt'
$ts = [IO.File]::ReadAllText($tsSrc).TrimStart([char]0xFEFF)
$nTs = ([regex]'(?m)^[a-z_0-9]+ = \{').Matches($ts).Count
# the header line may carry a comment (tiny_levant_town = {  # ...)
$ts2 = ([regex]'(?m)^([a-z_0-9]+ = \{[^\r\n]*)(\r?\n)').Replace($ts, '${1}${2}' + "`tearly_council_hall = 1`t# Urban Limit Reworked: town council (control comes from it, not the rank)" + '${2}')
$nAdded = ([regex]'early_council_hall = 1').Matches($ts2).Count
if ($nTs -lt 50 -or $nAdded -ne $nTs) { throw "town_setups: $nTs templates, $nAdded halls added - not written; re-check the generator" }
$tsDir = Split-Path $tsDst -Parent; if (-not (Test-Path $tsDir)) { New-Item -ItemType Directory -Path $tsDir -Force | Out-Null }
[IO.File]::WriteAllText($tsDst, "# GENERATED by Urban Limit Reworked\tools\regen_location_ranks.ps1 from vanilla + an early council hall in every template. Do not edit here.`n" + $ts2, $utf8bom)
Write-Host "ok  generated $tsDst ($nAdded templates)"
# Rank-upgrade goods (1.1): x2 vanilla for town / city / megalopolis (glass, masonry, lumber - goods only, the gold
# price is unchanged). Written to in_game/common/goods_demand/special_construction_demands.txt (same path, the rest of
# the file stays vanilla). Until 1.2.2 this was a hand-kept copy of the vanilla file.
$UPG_F = 2
$gdSrc = Join-Path $game 'in_game\common\goods_demand\special_construction_demands.txt'
$gdDst = Join-Path $mod  'in_game\common\goods_demand\special_construction_demands.txt'
$gd = [IO.File]::ReadAllText($gdSrc).TrimStart([char]0xFEFF)
foreach ($k in @('build_town_demand', 'build_city_demand', 'build_megalopolis_demand')) {
    $mB = [regex]::Match($gd, "(?s)(?<=(^|\n))$k = \{.*?\n\}")
    if (-not $mB.Success) { throw "goods_demand: block '$k' not found in vanilla - not written; re-check the generator" }
    $script:nG = 0
    $blk = ([regex]'(?m)^(\t(?:glass|masonry|lumber)\s*=\s*)([0-9.]+)').Replace($mB.Value, { param($m) $script:nG++; $m.Groups[1].Value + ([double]$m.Groups[2].Value * $UPG_F).ToString([Globalization.CultureInfo]::InvariantCulture) + "`t# Urban Limit Reworked: x$UPG_F vanilla ($($m.Groups[2].Value))" })
    if ($script:nG -ne 3) { throw "goods_demand: '$k' has $($script:nG) of glass / masonry / lumber (need 3) - not written; re-check the generator" }
    $gd = $gd.Substring(0, $mB.Index) + $blk + $gd.Substring($mB.Index + $mB.Length)
}
[IO.File]::WriteAllText($gdDst, "# GENERATED by Urban Limit Reworked\tools\regen_location_ranks.ps1 from vanilla; town / city / megalopolis upgrade goods x$UPG_F. Do not edit here.`n" + $gd, $utf8bom)
Write-Host "ok  generated $gdDst (rank-upgrade goods x$UPG_F)"
$t = "# GENERATED by Urban Limit Reworked\tools\regen_location_ranks.ps1 from vanilla + the urban allow delta. Do not edit here.`n" + $t.TrimStart([char]0xFEFF)
[IO.File]::WriteAllText($dst, $t, $utf8bom)
Write-Host "ok  generated $dst"
