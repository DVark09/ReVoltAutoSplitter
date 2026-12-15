# Run in Windows PowerShell 5.1 with RVGL 23.1030a1 open.
# Uses LiveSplit 1.8.37's ASL engine. Only local snapshots are changed.
param([Parameter(Mandatory)][string]$LiveSplitDirectory)

$ErrorActionPreference = 'Stop'
$game = @(Get-Process rvgl)
if ($game.Count -ne 1) { throw 'Open just one instance of RVGL.' }
$game = $game[0]
$previous = [Environment]::CurrentDirectory
Push-Location $LiveSplitDirectory
try {
    [Environment]::CurrentDirectory = (Get-Location).Path
    foreach ($dll in 'LiveSplit.Core.dll', 'Components/LiveSplit.ScriptableAutoSplit.dll') {
        [void][Reflection.Assembly]::LoadFrom((Resolve-Path $dll).Path)
    }

    function Assert-Action($name, $expected, $description) {
        $result = $methods.$name.Call($null, $vars, [ref]$version, [ref]$rate, $settings.Reader, $old, $current, $game)
        if ([bool]$result -ne $expected) { throw "$description returned '$result', expected $expected" }
        Write-Host "PASS $description"
    }

    foreach ($file in 'rvgl.asl', 'rvgl_custom.asl') {
        $scriptText = Get-Content "$PSScriptRoot/Files/$file" -Raw
        $asl = [LiveSplit.ASL.ASLParser]::Parse($scriptText)
        $methods = $asl.GetType().GetField('_methods', 'Instance,NonPublic').GetValue($asl)
        $settings = $asl.RunStartup($null)
        $version = ''
        $rate = 60.0
        $vars = New-Object System.Dynamic.ExpandoObject
        $methods.init.Call($null, $vars, [ref]$version, [ref]$rate, $settings.Reader, $null, $null, $game)
        if ($version -ne '23.1030a1') { throw "Unexpected version '$version'" }

        $states = $asl.GetType().GetField('_states', 'Instance,NonPublic').GetValue($asl)
        $state = $states['rvgl'] | Where-Object GameVersion -eq $version
        $null = $state.RefreshValues($game)
        $current = $state.Data
        $old = $state.Clone().Data
        $current.folder = [byte]0
        $current.Loading = [byte]0
        $old.Loading = [byte]1
        Assert-Action start $false 'menu load'
        $current.folder = [byte]110
        Assert-Action start $true 'race load'
        Assert-Action isLoading $false 'resume game time'
        $current.Loading = [byte]1
        Assert-Action isLoading $true 'pause game time'
        $current.Loading = $old.Loading = [byte]0

        if ($file -eq 'rvgl.asl') {
            $current.championshipLapCounter = 3
            $current.lapCounter = 3
            $old.lapCounter = 2
            Assert-Action split $true 'race finish'
            $old.lapCounter = 3
            Assert-Action split $false 'held finish'
            $current.folder = [byte]0
            Assert-Action reset $true 'quit mid-cup'
            $vars.split = 4
            Assert-Action reset $false 'between cups'
            $current.folder = [byte]110
            $current.championshipLapCounter = $current.lapCounter = 1
            $old.lapCounter = 0
            Assert-Action split $false 'one lap without NG+'
            $settings.Settings['NG+'].Value = $true
            Assert-Action split $true 'one lap in NG+'
            $settings.Settings['NG+'].Value = $false
            $settings.Settings['AllCups'].Value = $false
            $settings.Settings['100%'].Value = $true
            $old.Nhood1 = [byte]0
            $current.Nhood1 = [byte]1
            Assert-Action split $true 'progress increase'
            $current.Nhood1 = [byte]32
            Assert-Action split $false 'cup award'
            $current.Nhood1 = [byte]0
            $old.Nhood1 = [byte]32
            Assert-Action reset $true 'progress cleared'
            $settings.Settings['100%'].Value = $false
        }

        $settings.Settings['StuntArena'].Value = $true
        $current.stuntMax = $current.stuntStars = 20
        $old.stuntStars = 19
        Assert-Action split $true 'last star'
        $old.stuntStars = 20
        Assert-Action split $false 'held star total'
        if ($file -eq 'rvgl_custom.asl') {
            $settings.Settings['1less'].Value = $true
            $old.stuntStars = 18
            $current.stuntStars = 19
            Assert-Action split $true 'Max-1'
        }
    }
} finally {
    Pop-Location
    [Environment]::CurrentDirectory = $previous
}
