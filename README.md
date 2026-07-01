# XTClive

Schema-first JSON envelope output with provenance metadata for X+ / Cryptex-compatible flows.

## JSON Output Module

Use `ConvertTo-XPlusJson` from `JsonOutput.psm1` to emit the envelope:

```powershell
Import-Module ./JsonOutput.psm1

$inventory = @{ Repos = 42; Status = "DryRunComplete" }
$key = "cryptex://pqc-key-ref"

$report = $inventory | ConvertTo-XPlusJson -Source "github-importer" -PqcPrivateKey $key
$report | Set-Content "signed-migration-report.json"
```

Envelope schema is defined in `schemas/json-output-schema.json` with:

- `$id`: `urn:xplus:output:json:2026`
- strict `additionalProperties: false` at envelope and metadata/provenance levels
- provenance fields: `source`, `commitSha`, `pqcSignature`, `cbomRef`

## C# PQC Integration Stub

`src/XPlus.Cryptography.Pqc/PqcSigner.cs` provides an integration-oriented placeholder signer.

Notes:

- It is intentionally a simulation (`pqc-sim-sha256:*`) and not real ML-DSA cryptography.
- It is suitable for wiring and provenance flow testing.
- Replace with a vetted FIPS 204 implementation for production.
