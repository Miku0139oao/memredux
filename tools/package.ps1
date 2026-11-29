# Packages release artifacts into dist/:
#   - portable zip per architecture
#   - complete GPLv3 source archive (superproject + routine submodule)
#
# The NSIS installer is produced separately by packaging/memredux.nsi.
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$Version,

    [string]$OutDir = 'dist'
)

$ErrorActionPreference = 'Stop'

$repoRoot = Split-Path -Parent $PSScriptRoot
$distPath = Join-Path $repoRoot $OutDir
New-Item -ItemType Directory -Path $distPath -Force | Out-Null

function New-StagingDirectory {
    $path = Join-Path ([System.IO.Path]::GetTempPath()) ("memredux-" + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $path | Out-Null
    return $path
}

function New-PortableArchive {
    param(
        [string]$ArchDir,
        [string]$Suffix
    )

    $stage = New-StagingDirectory
    try {
        Copy-Item (Join-Path $repoRoot "bin\$ArchDir\memredux.exe") $stage
        foreach ($name in 'memredux.lng', 'License.txt', 'Readme.txt', 'History.txt') {
            Copy-Item (Join-Path $repoRoot "bin\$name") $stage
        }

        $zip = Join-Path $distPath "memredux-$Version-portable$Suffix.zip"
        Compress-Archive -Path (Join-Path $stage '*') -DestinationPath $zip -Force
        Write-Host "created $zip"
    }
    finally {
        Remove-Item $stage -Recurse -Force -ErrorAction SilentlyContinue
    }
}

function New-SourceArchive {
    $stage = New-StagingDirectory
    $root = Join-Path $stage "memredux-$Version"
    New-Item -ItemType Directory -Path $root | Out-Null

    try {
        # build files and project metadata
        $rootFiles = '.gitattributes', '.gitignore', '.gitmodules',
            'CHANGELOG.md', 'LICENSE', 'NOTICE', 'README.md', 'ROADMAP.md', 'VERSION',
            'build.bat', 'build_locale.bat',
            'memreduct.sln', 'memreduct.vcxproj', 'memreduct.vcxproj.filters', 'memreduct.vcxproj.user',
            'pubkey.asc'

        foreach ($file in $rootFiles) {
            $src = Join-Path $repoRoot $file
            if (Test-Path $src) {
                Copy-Item $src $root
            }
        }

        foreach ($dir in '.github', 'images', 'packaging', 'src', 'tools') {
            Copy-Item (Join-Path $repoRoot $dir) $root -Recurse
        }

        # locale sources and runtime data needed to rebuild the language pack
        $binDst = Join-Path $root 'bin'
        New-Item -ItemType Directory -Path $binDst | Out-Null
        Copy-Item (Join-Path $repoRoot 'bin\i18n') $binDst -Recurse
        foreach ($name in 'memredux.lng', 'License.txt', 'Readme.txt', 'History.txt') {
            Copy-Item (Join-Path $repoRoot "bin\$name") $binDst
        }

        # routine library sources (submodule checkout)
        $routineDst = Join-Path $root 'external\routine'
        New-Item -ItemType Directory -Path $routineDst -Force | Out-Null
        Copy-Item (Join-Path $repoRoot 'external\routine\*') $routineDst -Recurse
        Remove-Item (Join-Path $routineDst '.git') -Force -ErrorAction SilentlyContinue

        $zip = Join-Path $distPath "memredux-$Version-source.zip"
        Compress-Archive -Path $root -DestinationPath $zip -Force
        Write-Host "created $zip"
    }
    finally {
        Remove-Item $stage -Recurse -Force -ErrorAction SilentlyContinue
    }
}

New-PortableArchive -ArchDir '64' -Suffix ''
New-PortableArchive -ArchDir 'arm64' -Suffix '-arm64'
New-SourceArchive
