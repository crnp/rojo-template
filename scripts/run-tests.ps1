$envPath = Join-Path $PSScriptRoot "../.env"

Get-Content $envPath | ForEach-Object {
    if ($_ -match '^\s*([^#][^=]*)=(.*)$') {
        $name = $matches[1].Trim()
        $value = $matches[2].Trim()
        [Environment]::SetEnvironmentVariable($name, $value, "Process")
    }
}

Set-Location (Join-Path $PSScriptRoot "..")

lune run scripts/test