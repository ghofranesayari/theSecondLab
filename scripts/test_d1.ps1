param(
    [switch]$Coverage,
    [int]$MinCoverage = 20
)

$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
Set-Location $projectRoot

function Resolve-Python {
    $candidates = @(
        (Join-Path $projectRoot '.venv\Scripts\python.exe'),
        (Join-Path $projectRoot '.venv\bin\python')
    )

    foreach ($candidate in $candidates) {
        if (Test-Path $candidate) {
            return $candidate
        }
    }

    $pythonCommand = Get-Command python -ErrorAction SilentlyContinue
    if ($pythonCommand) {
        return $pythonCommand.Source
    }

    throw 'Python introuvable. Creez .venv via scripts\install_env.bat ou scripts\install_env.ps1'
}

function Restore-EnvVar {
    param(
        [Parameter(Mandatory = $true)][string]$Name,
        [string]$Value
    )

    if ([string]::IsNullOrEmpty($Value)) {
        Remove-Item "Env:$Name" -ErrorAction SilentlyContinue
    } else {
        Set-Item "Env:$Name" $Value
    }
}

$python = Resolve-Python

$runIdParts = @()
if ($env:GITHUB_RUN_ID) {
    $runIdParts += $env:GITHUB_RUN_ID
}
if ($env:GITHUB_JOB) {
    $runIdParts += $env:GITHUB_JOB
}
$runIdParts += [guid]::NewGuid().ToString('N')
$runId = $runIdParts -join '-'

$artifactsRoot = Join-Path $projectRoot '.pytest-artifacts'
$runRoot = Join-Path $artifactsRoot $runId
$pytestBaseTemp = Join-Path $runRoot 'pytest-basetemp'
$pytestCacheDir = Join-Path $runRoot 'pytest-cache'
$tempRoot = Join-Path $runRoot 'tmp'
$coverageFile = Join-Path $runRoot '.coverage'

$null = New-Item -ItemType Directory -Path $pytestBaseTemp -Force
$null = New-Item -ItemType Directory -Path $pytestCacheDir -Force
$null = New-Item -ItemType Directory -Path $tempRoot -Force

$previousEnv = @{
    TMP = $env:TMP
    TEMP = $env:TEMP
    TMPDIR = $env:TMPDIR
    COVERAGE_FILE = $env:COVERAGE_FILE
}

$env:TMP = $tempRoot
$env:TEMP = $tempRoot
$env:TMPDIR = $tempRoot
$env:COVERAGE_FILE = $coverageFile

$pytestArgs = @(
    '-m', 'pytest',
    '-c', 'pytest.ini',
    'tests_d1',
    '--basetemp', $pytestBaseTemp,
    '-o', "cache_dir=$pytestCacheDir",
    '-q'
)

if ($Coverage) {
    Write-Host "[INFO] Tests D1 avec couverture (seuil $MinCoverage%)."
    $pytestArgs += @(
        '--cov=src',
        '--cov=ui',
        '--cov-report=term-missing',
        "--cov-fail-under=$MinCoverage"
    )
} else {
    Write-Host '[INFO] Tests D1 sans couverture.'
}

$exitCode = 1

try {
    & $python @pytestArgs
    $exitCode = $LASTEXITCODE
} finally {
    Restore-EnvVar -Name 'TMP' -Value $previousEnv.TMP
    Restore-EnvVar -Name 'TEMP' -Value $previousEnv.TEMP
    Restore-EnvVar -Name 'TMPDIR' -Value $previousEnv.TMPDIR
    Restore-EnvVar -Name 'COVERAGE_FILE' -Value $previousEnv.COVERAGE_FILE

    if ($exitCode -eq 0) {
        Remove-Item -LiteralPath $runRoot -Recurse -Force -ErrorAction SilentlyContinue
    } else {
        Write-Warning "Artefacts de test conserves pour diagnostic: $runRoot"
    }
}

exit $exitCode
