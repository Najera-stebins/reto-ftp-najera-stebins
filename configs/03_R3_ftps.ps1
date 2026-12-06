# R3. FTPS explícito con certificado autofirmado y cifrado obligatorio
# Se ejecuta en srv-win (PowerShell como administrador)
Import-Module WebAdministration

$cert = New-SelfSignedCertificate -DnsName srv-win.empresa.test,srv-win -FriendlyName Certificado_FTPS_SRI -CertStoreLocation Cert:\LocalMachine\My

Set-ItemProperty IIS:\Sites\ftp1 -Name ftpServer.security.ssl.serverCertStoreName -Value My
Set-ItemProperty IIS:\Sites\ftp1 -Name ftpServer.security.ssl.serverCertHash -Value $cert.Thumbprint

# 1 = SslRequire en canal de control y canal de datos
Set-ItemProperty IIS:\Sites\ftp1 -Name ftpServer.security.ssl.controlChannelPolicy -Value 1
Set-ItemProperty IIS:\Sites\ftp1 -Name ftpServer.security.ssl.dataChannelPolicy -Value 1

Restart-Service ftpsvc

# Comprobación
Get-ItemProperty IIS:\Sites\ftp1 -Name ftpServer.security.ssl | Select serverCertHash,controlChannelPolicy,dataChannelPolicy
