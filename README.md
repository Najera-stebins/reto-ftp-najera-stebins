# Reto FTP corporativo · Estudio Creativo Galaxia

Servicios en Red (MP0227) · UD4 · Práctica 3 · 2º SMR, IES de Teis
Alumno: **Stebins Najera Lopez**

Repositorio remoto: https://github.com/Najera-stebins/reto-ftp-najera-stebins

## Qué es

Despliegue de un servidor FTP corporativo para una agencia de fotografía y diseño de Vigo con dos flujos de trabajo. El primero es la difusión pública de catálogos para clientes, sin identificarse. El segundo es la recepción segura de reportajes de fotógrafos externos, cada uno en su propio espacio.

## Sistema operativo elegido

**Windows Server 2022 con IIS, rol Servidor FTP.** Lo elegí porque reutilizo la máquina srv-win de la práctica 2, ya integrada en la red interna red-sri. Además IIS gestiona en un solo sitio el aislamiento por usuario, las reglas de autorización y el FTPS con certificado.

| Máquina | IP en red-sri | Papel |
|---|---|---|
| srv-win | 192.168.10.1/24 | Servidor FTP IIS, sitio ftp1, nombre srv-win.empresa.test |
| cliente-ftp, Ubuntu | 192.168.10.100/24 | Cliente de pruebas con ftp, lftp y curl |

## Requisitos cumplidos

| Requisito | Qué se ha hecho | Evidencia |
|---|---|---|
| R1 Repositorio público | anonymous enjaulado en LocalUser\Public con catalogo.txt. Descarga con 226, subida y borrado con 550 | Figura 1 |
| R2 Colaborador | Cuenta local fotografo sin inicio de sesión local ni RDP, raíz propia en LocalUser\fotografo, lectura y escritura | Figura 2 |
| R3 FTPS explícito | Certificado autofirmado Certificado_FTPS_SRI con SSL obligatorio en control y datos. Texto plano rechazado con 534 | Figuras 3 y 4 |
| Bitácora | 2 incidencias reales con síntoma, causa y solución | memoria.md |
| Versionado | Un commit por sesión | Figura 5 |

## Estructura

```
reto-ftp-najera-stebins/
├── README.md        Este fichero
├── memoria.md       Explicación del despliegue y bitácora de incidencias
├── figuras/         Figuras 1 a 5 y capturas extra del servidor
└── configs/         Scripts de PowerShell aplicados en srv-win, lftprc y script de pruebas del cliente
```

## Cómo desplegarlo

En srv-win, con PowerShell como administrador y en este orden:

1. `configs/01_R1_anonimo.ps1`: rol FTP, sitio ftp1, carpeta Public, permisos de solo lectura, banner y cortafuegos.
2. `configs/02_R2_fotografo.ps1`: usuario fotografo, denegación de inicio de sesión interactivo, carpeta propia, aislamiento y regla G_FTP.
3. `configs/03_R3_ftps.ps1`: certificado autofirmado y SSL obligatorio.

En cliente-ftp:

1. Añadir `192.168.10.1 srv-win.empresa.test srv-win` a /etc/hosts.
2. `sudo apt install lftp curl ftp` y copiar `configs/lftprc` a `~/.lftprc`.
3. Lanzar las pruebas con `bash configs/pruebas_cliente.sh 1`, cambiando el número del 1 al 4 según la figura.

## Plataforma Git elegida

**GitHub.** Ya tenía cuenta, es la plataforma más usada en empresas y proyectos libres, el repositorio público se puede consultar sin registrarse y muestra las imágenes y el Markdown directamente en el navegador. Para darlo de alta creé un repositorio vacío nuevo en github.com, sin README para que no chocara con el historial local. Después lo asocié con `git remote add origin https://github.com/Najera-stebins/reto-ftp-najera-stebins.git` y subí el trabajo con `git push -u origin main`.
