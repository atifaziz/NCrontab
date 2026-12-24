#requires -Version 7.4
#requires -PSEdition Core

[CmdletBinding(DefaultParameterSetName = 'Build', PositionalBinding = $false)]
param(
    [Parameter(Mandatory, ParameterSetName = 'Test')]
    [switch] $Test,

    [Parameter(Mandatory, ParameterSetName = 'Pack')]
    [switch] $Pack,

    [Parameter(ParameterSetName = 'Pack', Position = 0)]
    [string] $VersionSuffix
)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true

function Build {
    if ($IsWindows) {
        dotnet restore
        foreach ($configuration in 'Debug', 'Release') {
            dotnet build --no-restore -c $configuration
        }
    } else {
        foreach ($project in 'NCrontab', 'NCrontab.Signed') {
            dotnet restore $project
            foreach ($configuration in 'Debug', 'Release') {
                dotnet build --no-restore -c $configuration -f netstandard2.0 $project
            }
        }
        foreach ($project in 'NCrontabConsole', 'NCrontab.Tests') {
            dotnet restore $project
        }
        foreach ($configuration in 'Debug', 'Release') {
            dotnet build --no-restore -c $configuration NCrontabConsole
            foreach ($framework in 'net11.0', 'net10.0') {
                dotnet build --no-restore -c $configuration -f $framework NCrontab.Tests
            }
        }
    }
}

Push-Location -LiteralPath $PSScriptRoot
try {
    if ($Test) {
        dotnet tool restore
    }

    Build

    if ($Test) {
        if ($IsWindows) {
            foreach ($configuration in 'Debug', 'Release') {
                dotnet test --no-build -s NCrontab.Tests/.runsettings -c $configuration
            }
        } else {
            foreach ($framework in 'net11.0', 'net10.0') {
                foreach ($configuration in 'Debug', 'Release') {
                    dotnet test --no-build -c $configuration -f $framework -s NCrontab.Tests/.runsettings
                }
            }
        }
        dotnet reportgenerator '-reports:NCrontab.Tests/TestResults/*/coverage.cobertura.xml' `
            -targetdir:etc/coverage '-reporttypes:TextSummary;Html'
        Get-Content -LiteralPath etc/coverage/Summary.txt
    } elseif ($Pack) {
        $packArguments = @()
        if ($VersionSuffix) {
            $packArguments += '--version-suffix', $VersionSuffix
        }
        if (!$IsWindows) {
            foreach ($project in 'NCrontab', 'NCrontab.Signed') {
                dotnet build --no-restore -c Release -f net35 $project
            }
        }
        foreach ($project in 'NCrontab', 'NCrontab.Signed') {
            dotnet pack --no-build -c Release @packArguments $project
        }
    }
} finally {
    Pop-Location
}
