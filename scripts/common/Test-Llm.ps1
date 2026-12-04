[CmdletBinding()]
param(
    [string]$Model = 'all',
    [string]$Profile,
    [int]$StartupTimeoutSeconds = 900,
    [string]$VisionImage,
    [switch]$ConfigurationOnly,
    [switch]$RequireInstalledFiles,
    [switch]$IncludeDeferred,

    [string]$RootDirectory
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$rootDirectory = if ($RootDirectory) { (Resolve-Path -LiteralPath $RootDirectory).Path } else { Split-Path -Parent (Split-Path -Parent $PSScriptRoot) }
$launcherDirectory = Join-Path $rootDirectory 'scripts\models'
$catalog = Import-PowerShellDataFile -Path (Join-Path $rootDirectory 'config\catalog.psd1')
$resultDirectory = Join-Path $rootDirectory 'logs\validation'

if (-not $VisionImage) {
    $VisionImage = Join-Path $rootDirectory 'tests\assets\panels-1080p.png'
}
if ($Profile -and $Model -eq 'all') {
    throw 'Specify a model when filtering by profile.'
}
if ($Model -ne 'all' -and $catalog.Models -notcontains $Model) {
    throw "Unknown model '$Model'. Valid models: $($catalog.Models -join ', ')"
}

function Get-AssignmentValue {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Content,

        [Parameter(Mandatory = $true)]
        [string]$Name
    )

    $pattern = '(?m)^set "' + [regex]::Escape($Name) + '=(.*)"\r?$'
    $match = [regex]::Match($Content, $pattern)
    if (-not $match.Success) {
        throw "Launcher assignment '$Name' was not found."
    }
    return $match.Groups[1].Value
}

function Get-ArgumentValue {
    param(
        [Parameter(Mandatory = $true)]
        [string[]]$Arguments,

        [Parameter(Mandatory = $true)]
        [string]$Name
    )

    $index = [array]::IndexOf($Arguments, $Name)
    if ($index -lt 0 -or $index + 1 -ge $Arguments.Count) {
        throw "Launcher argument '$Name' has no value."
    }
    return $Arguments[$index + 1]
}

function Get-NormalizedPath {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Path
    )

    return [System.IO.Path]::GetFullPath($Path).TrimEnd([System.IO.Path]::DirectorySeparatorChar)
}

function Get-LauncherPlan {
    param(
        [Parameter(Mandatory = $true)]
        [System.IO.FileInfo]$Launcher,

        [Parameter(Mandatory = $true)]
        [hashtable]$ModelConfig,

        [Parameter(Mandatory = $true)]
        [bool]$RequireFiles
    )

    $content = Get-Content -LiteralPath $Launcher.FullName -Raw
    if ($content -match 'Start-Llm\.ps1') {
        throw "Launcher still delegates to Start-Llm.ps1: $($Launcher.FullName)"
    }
    if ($content -match '%\*') {
        throw "Launcher still accepts hidden pass-through arguments: $($Launcher.FullName)"
    }

    $serverPath = Get-NormalizedPath -Path ((Get-AssignmentValue -Content $content -Name 'SERVER').Replace('%LLM_ROOT%', $rootDirectory))
    if ($RequireFiles -and -not (Test-Path -LiteralPath $serverPath -PathType Leaf)) {
        throw "Runtime executable was not found: $serverPath"
    }

    $arguments = New-Object 'System.Collections.Generic.List[string]'
    foreach ($groupName in @(
        'MODEL_ARGS',
        'PERFORMANCE_ARGS',
        'NETWORK_ARGS',
        'REASONING_ARGS',
        'SAMPLING_ARGS',
        'RUNTIME_ARGS',
        'VISION_ARGS',
        'MTP_ARGS'
    )) {
        $assignment = Get-AssignmentValue -Content $content -Name $groupName
        foreach ($tokenMatch in [regex]::Matches($assignment, '"[^"]*"|\S+')) {
            $token = $tokenMatch.Value.Trim('"').Replace('%LLM_ROOT%', $rootDirectory)
            $arguments.Add($token)
        }
    }

    foreach ($requiredName in @('--model', '--ctx-size', '--host', '--port', '--alias')) {
        $count = @($arguments | Where-Object { $_ -eq $requiredName }).Count
        if ($count -ne 1) {
            throw "Launcher must contain exactly one '$requiredName' argument: $($Launcher.FullName)"
        }
    }

    $duplicateFlags = @(
        $arguments |
            Where-Object { $_.StartsWith('--') } |
            Group-Object |
            Where-Object { $_.Count -gt 1 }
    )
    if ($duplicateFlags.Count -gt 0) {
        throw "Launcher contains duplicate flags: $($duplicateFlags.Name -join ', ')"
    }

    $modelId = $Launcher.Directory.Name
    if ($ModelConfig.Id -ne $modelId) {
        throw "Manifest ID '$($ModelConfig.Id)' does not match launcher directory '$modelId'."
    }

    $aliases = @(
        (Get-ArgumentValue -Arguments $arguments.ToArray() -Name '--alias') -split ',' |
            ForEach-Object { $_.Trim() } |
            Where-Object { $_ -ne '' }
    )
    if ($aliases.Count -eq 0 -or $aliases[0] -ne $modelId) {
        throw "Launcher primary alias '$($aliases -join ',')' must start with model ID '$modelId': $($Launcher.FullName)"
    }

    $modelDirectory = Get-NormalizedPath -Path (Join-Path $rootDirectory $ModelConfig.RelativeDirectory)
    $declaredArtifactPaths = @{}
    foreach ($artifact in $ModelConfig.Artifacts) {
        $artifactPath = Get-NormalizedPath -Path (Join-Path $modelDirectory $artifact.File)
        $declaredArtifactPaths[$artifactPath.ToLowerInvariant()] = $artifactPath
    }

    $artifactPaths = New-Object 'System.Collections.Generic.List[string]'
    # --shard names one extra split file explicitly (Qwen4 keeps its n-gram table in shard 2), so it is validated like --model.
    foreach ($pathArgument in @('--model', '--shard', '--mmproj', '--spec-draft-model')) {
        if ($arguments -contains $pathArgument) {
            $pathValue = Get-NormalizedPath -Path (Get-ArgumentValue -Arguments $arguments.ToArray() -Name $pathArgument)
            if ($RequireFiles -and -not (Test-Path -LiteralPath $pathValue -PathType Leaf)) {
                throw "Launcher file for '$pathArgument' was not found: $pathValue"
            }
            if (-not $declaredArtifactPaths.ContainsKey($pathValue.ToLowerInvariant())) {
                throw "Launcher file for '$pathArgument' is not declared in config/models/$modelId.psd1: $pathValue"
            }
            $artifactPaths.Add($pathValue)
        }
    }

    $profileName = $Launcher.BaseName.Substring('start-'.Length)
    $contextSize = [int](Get-ArgumentValue -Arguments $arguments.ToArray() -Name '--ctx-size')

    return [pscustomobject]@{
        Model = $modelId
        Profile = $profileName
        Alias = $aliases[0]
        Aliases = $aliases
        LauncherPath = $Launcher.FullName
        ServerPath = $serverPath
        HostAddress = Get-ArgumentValue -Arguments $arguments.ToArray() -Name '--host'
        Port = [int](Get-ArgumentValue -Arguments $arguments.ToArray() -Name '--port')
        ContextSize = $contextSize
        Vision = $arguments -contains '--mmproj'
        Mtp = $arguments -contains '--spec-type'
        ArtifactPaths = $artifactPaths.ToArray()
        Arguments = $arguments.ToArray()
    }
}

$catalogModelIds = @($catalog.Models)
$duplicateCatalogIds = @($catalogModelIds | Group-Object | Where-Object { $_.Count -gt 1 })
if ($duplicateCatalogIds.Count -gt 0) {
    throw "Catalog contains duplicate model IDs: $($duplicateCatalogIds.Name -join ', ')"
}

$modelConfigs = @{}
foreach ($modelId in $catalogModelIds) {
    $manifestPath = Join-Path $rootDirectory ("config\models\{0}.psd1" -f $modelId)
    if (-not (Test-Path -LiteralPath $manifestPath -PathType Leaf)) {
        throw "Catalog manifest was not found: $manifestPath"
    }
    $modelConfig = Import-PowerShellDataFile -Path $manifestPath
    if ($modelConfig.Id -ne $modelId) {
        throw "Manifest ID '$($modelConfig.Id)' does not match catalog ID '$modelId': $manifestPath"
    }
    if (@($modelConfig.Artifacts).Count -eq 0) {
        throw "Manifest contains no artifacts: $manifestPath"
    }
    $modelConfigs[$modelId] = $modelConfig
}

$launchers = @(
    Get-ChildItem -LiteralPath $launcherDirectory -Filter 'start-*.cmd' -File -Recurse |
        Sort-Object FullName
)
$launcherModelIds = @($launchers | ForEach-Object { $_.Directory.Name } | Sort-Object -Unique)
$unknownLauncherModels = @($launcherModelIds | Where-Object { $catalogModelIds -notcontains $_ })
if ($unknownLauncherModels.Count -gt 0) {
    throw "Launcher directories are not registered in the catalog: $($unknownLauncherModels -join ', ')"
}
$modelsWithoutLaunchers = @($catalogModelIds | Where-Object { $launcherModelIds -notcontains $_ })
if ($modelsWithoutLaunchers.Count -gt 0) {
    throw "Catalog models have no launchers: $($modelsWithoutLaunchers -join ', ')"
}

if ($Model -ne 'all') {
    $launchers = @($launchers | Where-Object { $_.Directory.Name -eq $Model })
}
if ($Profile) {
    $launchers = @($launchers | Where-Object { $_.BaseName -eq "start-$Profile" })
}
if ($launchers.Count -eq 0) {
    throw 'No matching launchers were found.'
}

$requireFiles = (-not $ConfigurationOnly) -or $RequireInstalledFiles
$plans = New-Object 'System.Collections.Generic.List[object]'
foreach ($launcher in $launchers) {
    $plans.Add((Get-LauncherPlan -Launcher $launcher -ModelConfig $modelConfigs[$launcher.Directory.Name] -RequireFiles $requireFiles))
}

# Profile aliases name one launcher each, so they must be unique and must not shadow a model ID.
$profileAliasOwners = @{}
foreach ($plan in $plans) {
    foreach ($profileAlias in @($plan.Aliases | Select-Object -Skip 1)) {
        if ($catalogModelIds -contains $profileAlias) {
            throw "Profile alias '$profileAlias' collides with a catalog model ID: $($plan.LauncherPath)"
        }
        if ($profileAliasOwners.ContainsKey($profileAlias)) {
            throw "Profile alias '$profileAlias' is declared by more than one launcher: $($profileAliasOwners[$profileAlias]) and $($plan.LauncherPath)"
        }
        $profileAliasOwners[$profileAlias] = $plan.LauncherPath
    }
}

if (-not $Profile) {
    foreach ($selectedModelId in @($plans.Model | Sort-Object -Unique)) {
        $modelConfig = $modelConfigs[$selectedModelId]
        $modelDirectory = Get-NormalizedPath -Path (Join-Path $rootDirectory $modelConfig.RelativeDirectory)
        $declaredPaths = @(
            $modelConfig.Artifacts |
                ForEach-Object { (Get-NormalizedPath -Path (Join-Path $modelDirectory $_.File)).ToLowerInvariant() }
        )
        $referencedPaths = @(
            $plans |
                Where-Object { $_.Model -eq $selectedModelId } |
                ForEach-Object { $_.ArtifactPaths } |
                ForEach-Object { $_.ToLowerInvariant() } |
                Sort-Object -Unique
        )
        $unusedArtifacts = @($declaredPaths | Where-Object { $referencedPaths -notcontains $_ })
        if ($unusedArtifacts.Count -gt 0) {
            throw "Manifest artifacts are not referenced by any launcher for '$selectedModelId': $($unusedArtifacts -join ', ')"
        }
    }
}

$testCases = New-Object 'System.Collections.Generic.List[object]'
foreach ($plan in $plans) {
    $modelConfig = $modelConfigs[$plan.Model]
    if (-not $ConfigurationOnly -and -not $IncludeDeferred -and $Model -eq 'all' -and $modelConfig.DeferredInference) {
        Write-Host "Skipping deferred inference model: $($plan.Model)"
        continue
    }
    $testCases.Add($plan)
}

if ($testCases.Count -eq 0) {
    throw 'No matching test cases were found.'
}

New-Item -ItemType Directory -Path $resultDirectory -Force | Out-Null
$results = New-Object 'System.Collections.Generic.List[object]'

foreach ($testCase in $testCases) {
    $startedAt = Get-Date
    $status = 'Failed'
    $details = ''
    $process = $null

    Write-Host "Testing $($testCase.Model)/$($testCase.Profile)..."

    $timestamp = Get-Date -Format 'yyyyMMdd-HHmmss-fff'
    $logPrefix = Join-Path $resultDirectory "$($testCase.Model)-$($testCase.Profile)-$timestamp"
    $stdoutPath = "$logPrefix.stdout.log"
    $stderrPath = "$logPrefix.stderr.log"

    try {
        if ($ConfigurationOnly) {
            $status = 'Passed'
            $details = "Validated $($testCase.Arguments.Count) arguments."
            Write-Host "Passed $($testCase.Model)/$($testCase.Profile) configuration"
            continue
        }

        $commandLine = '/d /s /c ""{0}""' -f $testCase.LauncherPath
        $process = Start-Process -FilePath $env:ComSpec -ArgumentList $commandLine -WorkingDirectory (Split-Path -Parent $testCase.LauncherPath) -RedirectStandardOutput $stdoutPath -RedirectStandardError $stderrPath -PassThru
        $healthUri = "http://127.0.0.1:$($testCase.Port)/health"
        $deadline = (Get-Date).AddSeconds($StartupTimeoutSeconds)
        $healthy = $false

        while ((Get-Date) -lt $deadline) {
            if ($process.HasExited) {
                $stderrTail = if (Test-Path -LiteralPath $stderrPath) {
                    (Get-Content -LiteralPath $stderrPath -Tail 30) -join [Environment]::NewLine
                }
                else {
                    'No standard error log was created.'
                }
                throw "llama-server exited before becoming healthy.`n$stderrTail"
            }

            try {
                $healthResponse = Invoke-WebRequest -Uri $healthUri -UseBasicParsing -TimeoutSec 5
                if ($healthResponse.StatusCode -eq 200) {
                    $healthy = $true
                    break
                }
            }
            catch {
                # Model loading can temporarily return an error.
            }

            Start-Sleep -Seconds 2
        }

        if (-not $healthy) {
            throw "The server did not become healthy within $StartupTimeoutSeconds seconds."
        }

        $messageContent = 'Reply with exactly: pong'
        # A projector can be audio-only (LFM3-Audio), so the image goes only where the server reports vision.
        $sendImage = $testCase.Vision -and (Invoke-RestMethod -Uri "http://127.0.0.1:$($testCase.Port)/props" -TimeoutSec 10).modalities.vision
        if ($sendImage) {
            if (-not (Test-Path -LiteralPath $VisionImage -PathType Leaf)) {
                throw "Vision fixture was not found: $VisionImage"
            }
            $imageBytes = [System.IO.File]::ReadAllBytes($VisionImage)
            $imageBase64 = [Convert]::ToBase64String($imageBytes)
            $messageContent = @(
                @{ type = 'text'; text = 'Briefly describe the panel layout in this image.' }
                @{ type = 'image_url'; image_url = @{ url = "data:image/png;base64,$imageBase64" } }
            )
        }

        $requestBody = @{
            model = $testCase.Alias
            messages = @(
                @{ role = 'user'; content = $messageContent }
            )
            max_tokens = 16
            stream = $false
        } | ConvertTo-Json -Depth 8 -Compress

        $response = Invoke-RestMethod -Uri "http://127.0.0.1:$($testCase.Port)/v1/chat/completions" -Method Post -ContentType 'application/json' -Body $requestBody -TimeoutSec 300
        if (-not $response.choices -or $response.choices.Count -lt 1) {
            throw 'The response did not contain a completion choice.'
        }

        $message = $response.choices[0].message
        $responseParts = New-Object 'System.Collections.Generic.List[string]'
        foreach ($propertyName in @('content', 'reasoning_content')) {
            $property = $message.PSObject.Properties[$propertyName]
            if ($property -and -not [string]::IsNullOrWhiteSpace([string]$property.Value)) {
                $responseParts.Add([string]$property.Value)
            }
        }
        if ($responseParts.Count -eq 0) {
            throw 'The completion response was empty.'
        }

        $status = 'Passed'
        $details = ($responseParts -join ' ').Trim()
        Write-Host "Passed $($testCase.Model)/$($testCase.Profile)"
    }
    catch {
        $details = $_.Exception.Message
        Write-Warning "Failed $($testCase.Model)/$($testCase.Profile): $details"
    }
    finally {
        if (-not $ConfigurationOnly -and $process -and -not $process.HasExited) {
            $taskkillPath = Join-Path $env:SystemRoot 'System32\taskkill.exe'
            Start-Process -FilePath $taskkillPath -ArgumentList @('/PID', [string]$process.Id, '/T', '/F') -WindowStyle Hidden -Wait | Out-Null
            $process.Refresh()
            if (-not $process.HasExited) {
                throw "The test process tree for PID $($process.Id) did not stop."
            }
        }

        if (-not $ConfigurationOnly) {
            $releaseDeadline = (Get-Date).AddSeconds(30)
            $listeners = @()
            do {
                $listeners = @(Get-NetTCPConnection -State Listen -LocalPort $testCase.Port -ErrorAction SilentlyContinue)
                if ($listeners.Count -eq 0) {
                    break
                }
                Start-Sleep -Seconds 1
            } while ((Get-Date) -lt $releaseDeadline)

            if ($listeners.Count -gt 0) {
                Write-Warning "TCP port $($testCase.Port) remained in use after the test."
            }
        }

        $results.Add([pscustomobject]@{
            Model = $testCase.Model
            Profile = $testCase.Profile
            Status = $status
            StartedAt = $startedAt.ToString('o')
            DurationSeconds = [math]::Round(((Get-Date) - $startedAt).TotalSeconds, 2)
            Details = $details
        })
    }
}

$resultId = '{0}-{1}' -f (Get-Date -Format 'yyyyMMdd-HHmmss-fff'), ([guid]::NewGuid().ToString('N').Substring(0, 8))
$resultPrefix = if ($ConfigurationOnly) { 'configuration-tests' } else { 'smoke-tests' }
$resultPath = Join-Path $resultDirectory "$resultPrefix-$resultId.json"
$results | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $resultPath -Encoding UTF8
$results | Format-Table Model, Profile, Status, DurationSeconds -AutoSize
Write-Host "Results: $resultPath"

$failedResults = @($results | Where-Object { $_.Status -ne 'Passed' })
if ($failedResults.Count -gt 0) {
    throw "$($failedResults.Count) test(s) failed."
}
