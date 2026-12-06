# R2. Espacio de trabajo del colaborador fotografo, autenticado y enjaulado
# Se ejecuta en srv-win (PowerShell como administrador)
Import-Module WebAdministration

# Cuenta local fotografo, contraseña que no caduca y que no puede cambiar
$pw = Read-Host 'Contraseña para fotografo' -AsSecureString
New-LocalUser fotografo -FullName 'Fotografo colaborador' -Password $pw -PasswordNeverExpires -UserMayNotChangePassword

# Grupo de usuarios FTP y fuera del grupo Usuarios
Add-LocalGroupMember G_FTP -Member fotografo
Remove-LocalGroupMember Usuarios -Member fotografo -ErrorAction SilentlyContinue

# Sin acceso interactivo: denegar inicio de sesión local y por Escritorio remoto
secedit /export /cfg C:\s.inf /areas USER_RIGHTS
# Se añaden o completan en la sección [Privilege Rights]:
#   SeDenyInteractiveLogonRight = ...,fotografo
#   SeDenyRemoteInteractiveLogonRight = fotografo
secedit /configure /db C:\s.sdb /cfg C:\s.inf /areas USER_RIGHTS

# Carpeta propia dentro de LocalUser: es su raíz al conectarse
$d = 'C:\inetpub\ftproot\LocalUser\fotografo'
New-Item -ItemType Directory $d -Force
icacls $d /inheritance:d
icacls $d /remove Usuarios
icacls $d /grant 'fotografo:(OI)(CI)M'

# Aislamiento: cada usuario solo ve su directorio, sin directorios virtuales globales
Set-ItemProperty IIS:\Sites\ftp1 -Name ftpServer.userIsolation.mode -Value IsolateAllDirectories

# Autorización IIS: el grupo G_FTP lee y escribe
Add-WebConfiguration -Filter /system.ftpServer/security/authorization -PSPath IIS:\ -Location ftp1 -Value @{accessType='Allow';roles='G_FTP';permissions='Read,Write'}

Restart-Service ftpsvc
