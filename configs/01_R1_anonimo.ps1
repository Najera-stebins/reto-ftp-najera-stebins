# R1. Repositorio público con acceso anónimo de solo lectura
# Se ejecuta en srv-win (Windows Server, PowerShell como administrador)
Import-Module WebAdministration

# Rol FTP de IIS y consola de administración
Install-WindowsFeature Web-Ftp-Server,Web-Mgmt-Console

# Sitio FTP ftp1 en el puerto 21
New-WebFtpSite -Name ftp1 -Port 21 -PhysicalPath C:\inetpub\ftproot -Force
& $env:windir\system32\inetsrv\appcmd.exe set vdir "ftp1/" -physicalPath:C:\inetpub\ftproot

# Autenticación anónima y básica
Set-ItemProperty IIS:\Sites\ftp1 -Name ftpServer.security.authentication.anonymousAuthentication.enabled -Value $true
Set-ItemProperty IIS:\Sites\ftp1 -Name ftpServer.security.authentication.basicAuthentication.enabled -Value $true

# Carpeta pública del anónimo dentro de la estructura de aislamiento
New-Item -ItemType Directory C:\inetpub\ftproot\LocalUser\Public -Force
'Catalogo y tarifas 2027 - Estudio Creativo Galaxia' | Out-File C:\inetpub\ftproot\LocalUser\Public\catalogo.txt -Encoding ascii

# NTFS: IUSR (cuenta del anónimo) solo lectura y ejecución
icacls C:\inetpub\ftproot /grant 'IUSR:(RX)'
icacls C:\inetpub\ftproot\LocalUser /grant 'IUSR:(RX)'
icacls C:\inetpub\ftproot\LocalUser\Public /inheritance:d
icacls C:\inetpub\ftproot\LocalUser\Public /grant 'IUSR:(OI)(CI)RX'

# Reglas de autorización de IIS: anónimo solo lectura
Clear-WebConfiguration -Filter /system.ftpServer/security/authorization -PSPath IIS:\ -Location ftp1
Add-WebConfiguration -Filter /system.ftpServer/security/authorization -PSPath IIS:\ -Location ftp1 -Value @{accessType='Allow';users='?';permissions='Read'}

# Mensaje de bienvenida
Set-ItemProperty IIS:\Sites\ftp1 -Name ftpServer.messages.bannerMessage -Value 'Servidor FTP corporativo de Empresa (SRI). Acceso restringido y monitorizado.'

# Cortafuegos: reglas del servicio FTP y del proceso svchost para el modo pasivo
Enable-NetFirewallRule -DisplayGroup 'Servidor FTP'
New-NetFirewallRule -DisplayName 'Proceso host para los servicios de Windows' -Program "$env:windir\system32\svchost.exe" -Direction Inbound -Action Allow -Profile Private,Public

Restart-Service ftpsvc
