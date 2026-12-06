# Memoria del reto · Servidor FTP corporativo

**Alumno:** Stebins Najera Lopez · **Módulo:** Servicios en Red (MP0227) · **Unidad:** UD4 · Práctica 3

## 1. Escenario y plataforma elegida

Estudio Creativo Galaxia necesita un servidor de ficheros con dos usos: los clientes descargan catálogos sin identificarse y los fotógrafos externos entregan reportajes de forma segura, cada uno en su propio espacio.

He elegido **Windows Server con IIS** y he reutilizado las máquinas de la práctica 2 en VirtualBox:

| Máquina | Sistema | Red interna red-sri | Papel |
|---|---|---|---|
| srv-win | Windows Server 2022 | 192.168.10.1/24 | Servidor FTP IIS, sitio ftp1 |
| cliente-ftp | Ubuntu | 192.168.10.100/24 | Cliente de pruebas: ftp, lftp, curl |

En el cliente, el fichero /etc/hosts tiene la línea `192.168.10.1 srv-win.empresa.test srv-win` para resolver el nombre del servidor.

La idea general es como un edificio de oficinas. El vestíbulo con folletos es la carpeta Public, donde cualquiera entra y coge un catálogo pero no puede dejar nada. Cada fotógrafo tiene su despacho con llave, LocalUser\fotografo, y no puede abrir el de otros. La puerta del edificio solo se abre con tarjeta cifrada: es FTPS, sin cifrado no se entra.

## 2. R1. Repositorio público anónimo de solo lectura

Ficheros y rutas: `C:\inetpub\ftproot\LocalUser\Public\catalogo.txt`, configuración en `C:\Windows\System32\inetsrv\config\applicationHost.config`. Comandos aplicados en `configs/01_R1_anonimo.ps1`.

1. Rol Servidor FTP de IIS y sitio ftp1 en el puerto 21 con raíz `C:\inetpub\ftproot`.
2. Autenticación anónima activada. El anónimo usa la cuenta IUSR.
3. Por el modo de aislamiento, el anónimo cae siempre en `LocalUser\Public` y esa carpeta es su raíz `/`, así que no puede subir de nivel.
4. Doble candado de solo lectura: NTFS da a IUSR solo lectura y ejecución, y la regla de autorización de IIS permite a los usuarios anónimos solo Read.

Resultado, Figura 1: el anónimo descarga catalogo.txt con **226 Transfer complete**, la subida de intento.txt y el borrado de leeme_publico.txt devuelven **550**, y PWD responde **257 "/"**.

![Figura 1](figuras/figura1_anonimo.png)
*Figura 1. Anonymous: descarga con 226, subida y borrado denegados con 550, enjaulado en /.*

## 3. R2. Espacio del colaborador fotografo

Comandos en `configs/02_R2_fotografo.ps1`.

1. Cuenta local **fotografo**, contraseña sin caducidad, miembro de G_FTP y **fuera del grupo Usuarios**.
2. **Sin acceso interactivo:** con secedit se añade fotografo a *Denegar el inicio de sesión local* (SeDenyInteractiveLogonRight) y a *Denegar el inicio de sesión a través de Servicios de Escritorio remoto* (SeDenyRemoteInteractiveLogonRight). Tampoco está en el grupo Usuarios de escritorio remoto.
3. Carpeta `C:\inetpub\ftproot\LocalUser\fotografo` sin herencia, sin el grupo Usuarios y con permiso Modificar solo para fotografo.
4. Aislamiento **Directorio de nombres de usuario, deshabilitar directorios virtuales globales** (IsolateAllDirectories). Al conectar, su raíz es su carpeta.
5. Regla de autorización IIS: G_FTP con Read y Write.

![Configuración de fotografo en el servidor](figuras/extra_fotografo_servidor.png)
*Cuenta fotografo, miembros de G_FTP, derechos de denegación de inicio de sesión y permisos NTFS de su carpeta.*

Resultado, Figura 2: PWD devuelve **257 "/"** antes y después de `cd ..`. El intento de entrar en /Public da **550** y la subida de reportaje_boda.txt termina con **226**.

![Figura 2](figuras/figura2_fotografo.png)
*Figura 2. fotografo enjaulado en su raíz, sin acceso a Public, y subida completada con 226.*

## 4. R3. FTPS explícito con cifrado obligatorio

Comandos en `configs/03_R3_ftps.ps1`. Se crea el certificado autofirmado Certificado_FTPS_SRI para srv-win.empresa.test y se asigna a ftp1. En Configuración SSL de FTP se marca **Requerir conexiones SSL**, que en el fichero de configuración son controlChannelPolicy y dataChannelPolicy en SslRequire.

![Configuración SSL de FTP](figuras/extra_ssl_iis.png)
*Configuración SSL de FTP del sitio ftp1 con el certificado y Requerir conexiones SSL.*

Resultado, Figura 3: con el cliente ftp clásico, el servidor responde **534 Policy requires SSL** al comando USER, antes de pedir la contraseña.

![Figura 3](figuras/figura3_rechazo_plano.png)
*Figura 3. Conexión en texto plano de fotografo rechazada con 534 antes de enviar la clave.*

Resultado, Figura 4: con curl se ve AUTH TLS con respuesta 234, la negociación TLS 1.2 con ECDHE-RSA-AES256-GCM-SHA384, el certificado CN=srv-win.empresa.test, **230 User logged in**, PROT P para cifrar también los datos y el listado de la carpeta. La opción -k es necesaria porque el certificado es autofirmado.

![Figura 4](figuras/figura4_tls.png)
*Figura 4. Conexión FTPS con curl: negociación TLS correcta y canal de datos protegido.*

Nota: al exigir SSL en todo el sitio, el anónimo también tiene que entrar cifrado. Por eso la Figura 1 está hecha con lftp configurado con `ftp:ssl-force true`, fichero `configs/lftprc`. Para las pruebas de las Figuras 1 a 4 he usado el script `configs/pruebas_cliente.sh`, que muestra cada comando antes de ejecutarlo.

## 5. Verificación rápida

| Prueba | Comando en cliente-ftp | Esperado |
|---|---|---|
| Resolución y red | `ping -c2 srv-win.empresa.test` | Respuesta de 192.168.10.1 |
| R1 | `lftp -u anonymous,a srv-win.empresa.test -e 'get catalogo.txt; put intento.txt; bye'` | 226 y 550 |
| R2 | `lftp -u fotografo srv-win.empresa.test -e 'quote PWD; put reportaje_boda.txt; bye'` | 257 "/" y 226 |
| R3 plano | `ftp srv-win.empresa.test` y usuario fotografo | 534 |
| R3 TLS | `curl -v -k --ssl-reqd --user fotografo ftp://srv-win.empresa.test/` | TLS y 230 |

En el servidor: `Get-Service ftpsvc`, `Get-WebSite ftp1` y el registro `C:\inetpub\logs\LogFiles\FTPSVC2\`.

## 6. Control de versiones

El trabajo está en GitHub, en https://github.com/Najera-stebins/reto-ftp-najera-stebins, con un commit por sesión. La Figura 5 se hizo en cliente-ftp clonando el repositorio remoto y ejecutando `git log --oneline`.

![Figura 5](figuras/figura5_gitlog.png)
*Figura 5. Historial de commits por sesión, clonado desde GitHub en cliente-ftp.*

## 7. Bitácora de incidencias

**Incidencia 1. Usuario sin carpeta de inicio**
- **Síntoma:** `530 User cannot log in, home directory inaccessible.` al entrar con un usuario aislado.
- **Causa técnica:** el registro FTPSVC mostraba el estado win32 123. El directorio virtual raíz del sitio ftp1 tenía la ruta física vacía, así que IIS no podía construir la ruta `LocalUser\usuario`. Además IUSR no tenía lectura en ftproot ni en LocalUser.
- **Solución:** `appcmd set vdir "ftp1/" -physicalPath:C:\inetpub\ftproot`, después `icacls C:\inetpub\ftproot /grant IUSR:(RX)` y lo mismo en LocalUser, y por último `Restart-Service ftpsvc`.

**Incidencia 2. El anónimo rechazado tras activar FTPS**
- **Síntoma:** con el cliente ftp clásico, el usuario anonymous recibía `534 Policy requires SSL.` y `Login failed`.
- **Causa técnica:** la directiva Requerir conexiones SSL de IIS se aplica a todo el sitio, también al acceso anónimo, y el cliente ftp de Ubuntu no soporta TLS.
- **Solución:** mantener el cifrado obligatorio y usar un cliente con TLS. En `~/.lftprc` se pusieron `set ftp:ssl-force true` y `set ssl:verify-certificate no`, este último por ser un certificado autofirmado. Con eso el anónimo descarga con 226 y sigue sin poder subir, con 550.
