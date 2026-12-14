# GitHub Manager — Instalador remoto para Windows

Este repositorio publica únicamente el script de instalación y actualización. El código fuente y los paquetes de distribución se mantienen en el repositorio privado `m4570r2/github-manager`.

## Requisitos

- Windows 10/11 con Windows PowerShell 5.1 y conexión a Internet.
- Cuenta de GitHub con acceso de lectura al repositorio privado de distribución.
- GitHub CLI; el instalador intenta instalarlo con WinGet si no está disponible.
- Permisos suficientes para instalar las dependencias y escribir en el directorio de instalación.

## Instalar o actualizar

Cierre GitHub Manager si está abierto. Revise el contenido del script antes de ejecutarlo. Desde PowerShell, use:

```powershell
irm https://raw.githubusercontent.com/m4570r2/github-manager-instalador/main/instalar.ps1 | iex
```

El instalador comprueba la autenticación de GitHub CLI, descarga el paquete y su SHA256 de la misma Release, valida la integridad y ejecuta el instalador incluido. Si no hay una sesión válida, solicita iniciar sesión mediante el navegador. No se incluyen credenciales en este repositorio.

## Actualizaciones

El comando es el mismo para instalaciones nuevas y actualizaciones. El mantenedor publica las versiones estables en Releases del repositorio privado, con los archivos `GitHub_Manager.zip` y `SHA256.txt` (64 caracteres hexadecimales). El script consulta la Release más reciente seleccionada por GitHub; no debe seleccionarse una versión preliminar como Latest.

## Seguridad

SHA256 comprueba la integridad, no sustituye una firma digital independiente. `irm | iex` ejecuta código remoto: utilícelo solo si confía en el repositorio y ha revisado el script. Para revisar primero el archivo, puede descargarlo sin ejecutarlo con `Invoke-WebRequest` y leerlo con `Get-Content`.

El código fuente y las credenciales no deben publicarse en este repositorio. La ejecución completa en Windows debe comprobarse después de publicar la primera Release y este instalador.
