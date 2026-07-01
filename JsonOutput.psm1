Set-StrictMode -Version Latest

$script:XPlusJsonSchemaVersion = "urn:xplus:output:json:2026"

function New-XPlusPqcSignature {
    param(
        [Parameter(Mandatory = $true)]
        [AllowNull()]
        [object]$Data,

        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string]$PrivateKey
    )

    $json = $Data | ConvertTo-Json -Depth 100 -Compress
    $material = "$PrivateKey|$json"
    $bytes = [System.Text.Encoding]::UTF8.GetBytes($material)
    $sha256 = [System.Security.Cryptography.SHA256]::Create()
    try {
        $hashBytes = $sha256.ComputeHash($bytes)
    }
    finally {
        $sha256.Dispose()
    }

    $hexBuilder = New-Object -TypeName System.Text.StringBuilder
    foreach ($b in $hashBytes) {
        [void]$hexBuilder.AppendFormat('{0:x2}', $b)
    }
    $hex = $hexBuilder.ToString()

    return "pqc-sim-sha256:$hex"
}

function ConvertFrom-XPlusBase64Seed {
    param(
        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string]$Seed
    )

    try {
        $seedBytes = [System.Convert]::FromBase64String($Seed)
    }
    catch {
        throw "PqcPrivateKeySeed must be valid base64 key material."
    }

    if ($seedBytes.Length -eq 0) {
        throw "PqcPrivateKeySeed must not decode to an empty byte array."
    }

    $seedHex = [System.BitConverter]::ToString($seedBytes).Replace('-', '').ToLowerInvariant()
    return "seed:$seedHex"
}

function ConvertTo-XPlusJson {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true, ValueFromPipeline = $true)]
        [Alias("Data")]
        [AllowNull()]
        [object]$InputObject,

        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string]$Source,

        [Parameter()]
        [ValidatePattern('^[0-9a-f]{7,40}$|^unknown-[0-9]{8}$')]
        [string]$CommitSha = "unknown-$((Get-Date).ToUniversalTime().ToString('yyyyMMdd'))",

        [Parameter()]
        [ValidateSet("success", "warning", "error")]
        [string]$Status = "success",

        [Parameter()]
        [string[]]$Messages = @(),

        [Parameter()]
        [string]$PqcPrivateKey,

        [Parameter()]
        [string]$PqcPrivateKeySeed,

        [Parameter()]
        [switch]$AsObject
    )

    begin {
        $pipelineItems = [System.Collections.Generic.List[object]]::new()
    }

    process {
        $pipelineItems.Add($InputObject)
    }

    end {
        $dataPayload = if ($pipelineItems.Count -le 1) {
            if ($pipelineItems.Count -eq 0) { $null } else { $pipelineItems[0] }
        }
        else {
            $pipelineItems.ToArray()
        }

        if (-not [string]::IsNullOrWhiteSpace($PqcPrivateKey) -and -not [string]::IsNullOrWhiteSpace($PqcPrivateKeySeed)) {
            throw "Provide either PqcPrivateKey or PqcPrivateKeySeed, not both."
        }

        $pqcKeyMaterial = $null
        if (-not [string]::IsNullOrWhiteSpace($PqcPrivateKey)) {
            $pqcKeyMaterial = $PqcPrivateKey
        }
        elseif (-not [string]::IsNullOrWhiteSpace($PqcPrivateKeySeed)) {
            $pqcKeyMaterial = ConvertFrom-XPlusBase64Seed -Seed $PqcPrivateKeySeed
        }

        $pqcSignature = $null
        if (-not [string]::IsNullOrWhiteSpace($pqcKeyMaterial)) {
            $pqcSignature = New-XPlusPqcSignature -Data $dataPayload -PrivateKey $pqcKeyMaterial
        }

        $outputObject = [ordered]@{
            data     = $dataPayload
            metadata = [ordered]@{
                generatedAt   = (Get-Date).ToUniversalTime().ToString("o")
                schemaVersion = $script:XPlusJsonSchemaVersion
                provenance    = [ordered]@{
                    source       = $Source
                    commitSha    = $CommitSha
                    pqcSignature = $pqcSignature
                    cbomRef      = "urn:xplus:cbom:$([guid]::NewGuid().ToString())"
                }
            }
            status   = $Status
            messages = $Messages
        }

        if ($AsObject) {
            return [pscustomobject]$outputObject
        }

        return ($outputObject | ConvertTo-Json -Depth 100)
    }
}

Export-ModuleMember -Function ConvertTo-XPlusJson
