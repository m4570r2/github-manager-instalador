# GitHub Manager - bootstrap permanente para Windows PowerShell 5.1+
# Publicar solamente este archivo en el repositorio publico de instalacion.
& {
    $ErrorActionPreference = 'Stop'
    $repo = 'm4570r2/github-manager'
    $tmp = Join-Path ([IO.Path]::GetTempPath()) ('GitHubManager_' + [guid]::NewGuid().ToString('N'))
    $oldPath = $env:Path
    $oldTls = [Net.ServicePointManager]::SecurityProtocol
    $saved = @{}
    $vars = @('GH_TOKEN','GITHUB_TOKEN','GH_HOST','GH_PROMPT_DISABLED')
    foreach ($name in $vars) { $saved[$name] = [Environment]::GetEnvironmentVariable($name,'Process') }
    function Invoke-NativeChecked([string]$Exe,[string[]]$Arguments) {
        $ErrorActionPreference = 'Continue'
        $PSNativeCommandUseErrorActionPreference = $false
        & $Exe @Arguments
        if ($LASTEXITCODE -ne 0) { throw ('Fallo de '+$Exe+' (codigo '+$LASTEXITCODE+').') }
    }
    function Refresh-Path {
        $env:Path = [Environment]::GetEnvironmentVariable('Path','Machine') + ';' + [Environment]::GetEnvironmentVariable('Path','User') + ';' + $oldPath
        foreach ($p in @("$env:ProgramFiles\GitHub CLI", "$env:LOCALAPPDATA\Microsoft\WinGet\Links")) { if (Test-Path -LiteralPath $p) { $env:Path += ';'+$p } }
    }
    function Test-Auth([string]$Exe) {
        $ErrorActionPreference = 'Continue'
        $PSNativeCommandUseErrorActionPreference = $false
        try { & $Exe auth status --hostname github.com 2>$null | Out-Null; return ($LASTEXITCODE -eq 0) } catch { return $false }
    }
    try {
        Write-Host 'GitHub Manager | Instalacion y actualizacion desde GitHub' -ForegroundColor Cyan
        Write-Host 'Cierre GitHub Manager antes de continuar.'
        # No borrar variables persistentes ni credenciales del usuario.
        foreach ($name in $vars) { Remove-Item -LiteralPath ('Env:'+ $name) -ErrorAction SilentlyContinue }
        [Net.ServicePointManager]::SecurityProtocol = $oldTls -bor [Net.SecurityProtocolType]::Tls12
        Refresh-Path
        if (-not (Get-Command gh.exe -ErrorAction SilentlyContinue)) {
            if (-not (Get-Command winget.exe -ErrorAction SilentlyContinue)) { throw 'Falta winget. Instale App Installer desde Microsoft Store o GitHub CLI desde https://cli.github.com/ y ejecute nuevamente.' }
            Write-Host '[1/5] Instalando GitHub CLI...'
            Invoke-NativeChecked 'winget.exe' @('install','--id','GitHub.cli','--exact','--accept-package-agreements','--accept-source-agreements')
            Refresh-Path
        }
        $gh = (Get-Command gh.exe -CommandType Application -ErrorAction Stop | Select-Object -First 1).Source
        Write-Host '[2/5] Comprobando autenticacion...'
        if (-not (Test-Auth $gh)) {
            Invoke-NativeChecked $gh @('auth','login','--hostname','github.com','--git-protocol','https','--web')
        }
        if (-not (Test-Auth $gh)) { throw 'No se pudo autenticar en GitHub.' }
        Write-Host '[3/5] Consultando ultima Release estable...'
        $tag = (& $gh release view --repo $repo --json tagName --jq '.tagName' | Out-String).Trim()
        if ($LASTEXITCODE -ne 0 -or $tag -notmatch '^v?[0-9]+\.[0-9]+\.[0-9]+$') { throw 'No hay una Release estable accesible. Verifique permisos y publicacion.' }
        [IO.Directory]::CreateDirectory($tmp) | Out-Null
        # Descargar ambos archivos de la misma version, incluso si aparece una Release nueva.
        Invoke-NativeChecked $gh @('release','download',$tag,'--repo',$repo,'--pattern','GitHub_Manager.zip','--pattern','SHA256.txt','--dir',$tmp)
        $zip = Join-Path $tmp 'GitHub_Manager.zip'
        $hashFile = Join-Path $tmp 'SHA256.txt'
        $expected = (Get-Content -LiteralPath $hashFile -Raw).Trim()
        if ($expected -notmatch '^[A-Fa-f0-9]{64}$') { throw 'SHA256.txt invalido.' }
        if ((Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash -ne $expected) { throw 'El paquete no coincide con su SHA256. Instalacion cancelada.' }
        Write-Host ('[4/5] Integridad correcta: '+$tag) -ForegroundColor Green
        $extract = Join-Path $tmp 'extraido'
        Expand-Archive -LiteralPath $zip -DestinationPath $extract
        $installer = Join-Path $extract 'INSTALAR.ps1'
        if (-not (Test-Path -LiteralPath $installer -PathType Leaf)) { throw 'El paquete no contiene INSTALAR.ps1.' }
        Write-Host '[5/5] Ejecutando instalador local...'
        $ps = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
        Invoke-NativeChecked $ps @('-NoProfile','-ExecutionPolicy','Bypass','-File',$installer)
        Write-Host ('[OK] Instalacion / actualizacion completada: '+$tag) -ForegroundColor Green
    } finally {
        foreach ($name in $vars) { [Environment]::SetEnvironmentVariable($name,$saved[$name],'Process') }
        $env:Path = $oldPath
        [Net.ServicePointManager]::SecurityProtocol = $oldTls
        if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue }
    }
}
