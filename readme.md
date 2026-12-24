# Sentinel

Sentinel es un software de código abierto orientado al monitoreo de redes, dispositivos y sistemas informáticos.

El proyecto tiene como objetivo desarrollar una plataforma centralizada capaz de supervisar la disponibilidad, el rendimiento y el estado operativo de diferentes dispositivos, mediante la recolección de métricas, la evaluación de condiciones y la detección automática de problemas.

Su desarrollo está inspirado en plataformas de monitoreo como Zabbix, buscando construir una solución modular, extensible y escalable utilizando el ecosistema .NET.

## Objetivos

- Monitorear dispositivos y servicios de red.
- Recolectar y almacenar métricas de forma periódica.
- Detectar problemas mediante reglas configurables.
- Visualizar métricas históricas y estados operativos.
- Implementar notificaciones y alertas automáticas.
- Incorporar agentes de monitoreo para diferentes sistemas operativos.
- Desarrollar herramientas de descubrimiento y visualización de redes.
- Proporcionar un sistema centralizado de autenticación y control de acceso basado en roles.

## Tecnologías

| Tecnología | Propósito |
|---|---|
| C# / .NET 10 | Desarrollo del núcleo del sistema |
| ASP.NET Core | API REST, autenticación y autorización |
| .NET Worker Service | Servicios en segundo plano |
| SignalR | Comunicación en tiempo real |
| SQL Server | Persistencia de datos |
| ADO.NET | Acceso a datos sin ORM |
| SQL Server Database Project | Gestión del esquema de base de datos |
| Angular | Interfaz web |
| TypeScript | Desarrollo frontend |
| SCSS | Estilos de la interfaz |
| xUnit | Pruebas automatizadas |
| GitHub Actions | Integración continua |

## Arquitectura

Sentinel está diseñado mediante una arquitectura modular, separando las responsabilidades del dominio, la lógica de aplicación, la infraestructura, el motor de monitoreo y las interfaces de comunicación.

| Proyecto | Responsabilidad |
|---|---|
| Sentinel.Domain | Entidades, enumeraciones y reglas del dominio |
| Sentinel.Application | Casos de uso y contratos de aplicación |
| Sentinel.Infrastructure | Persistencia, acceso a datos e integraciones |
| Sentinel.Engine | Planificación, recolección y procesamiento de métricas |
| Sentinel.Contracts | Contratos de comunicación entre componentes |
| Sentinel.Server | Servicio central de monitoreo |
| Sentinel.Agent | Agente de recolección de métricas locales |
| Sentinel.Api | API REST y comunicación en tiempo real |
| Sentinel.Web | Interfaz web de administración y monitoreo |
| Sentinel.Database | Definición y gestión de la base de datos |

## Seguridad y control de acceso

Sentinel adopta un modelo de seguridad basado en la separación entre autenticación y autorización.

- **Autenticación:** verificación de la identidad del usuario mediante sus credenciales y estado de cuenta.
- **Autorización:** determinación de las operaciones que puede realizar un usuario autenticado.

### Modelo RBAC

La autorización se basa en RBAC (Role-Based Access Control), un modelo de control de acceso en el que los permisos se asignan a roles y los roles se asignan a usuarios.

Este modelo permite administrar los privilegios de forma centralizada, evitando asignaciones individuales de permisos y facilitando la aplicación del principio de mínimo privilegio.

| Entidad | Responsabilidad |
|---|---|
| `Users` | Identidad, credenciales y estado de los usuarios |
| `Roles` | Agrupaciones configurables de permisos |
| `Permissions` | Catálogo de operaciones autorizables |
| `UserRoles` | Relación entre usuarios y roles |
| `RolePermissions` | Relación entre roles y permisos |

```mermaid
erDiagram
    Users ||--o{ UserRoles : has
    Roles ||--o{ UserRoles : assigned
    Roles ||--o{ RolePermissions : contains
    Permissions ||--o{ RolePermissions : granted
```

### Roles y permisos

El sistema contempla roles predefinidos y roles personalizados.

| Rol predefinido | Responsabilidad |
|---|---|
| Administrator | Administración completa del sistema |
| Operator | Operación y gestión del monitoreo |
| Viewer | Consulta y visualización de información |

Los roles predefinidos estarán protegidos contra modificaciones administrativas, mientras que los roles personalizados podrán configurarse según las necesidades de cada organización.

Los permisos serán definidos por el software mediante códigos funcionales que identifican operaciones específicas.

| Permiso | Responsabilidad |
|---|---|
| `hosts.read` | Consultar dispositivos |
| `hosts.create` | Crear dispositivos |
| `hosts.update` | Modificar dispositivos |
| `metrics.read` | Consultar métricas |
| `problems.acknowledge` | Reconocer problemas |
| `users.create` | Crear usuarios |
| `roles.assign` | Asignar roles |

### Funcionamiento de la autorización

1. El usuario proporciona sus credenciales.
2. El backend verifica su identidad y estado de cuenta.
3. Se recuperan los roles habilitados asignados al usuario.
4. Se recuperan los permisos asociados a dichos roles.
5. Se unifican los permisos, eliminando duplicados.
6. Se autoriza cada operación según el permiso requerido.

Los permisos efectivos de un usuario corresponden a la unión de los permisos concedidos mediante todos sus roles habilitados.

El sistema aplica una política de denegación por defecto: toda operación protegida requiere un permiso explícitamente concedido.

### Estrategias de seguridad

- Almacenamiento de contraseñas mediante hashing seguro.
- Bloqueo temporal de cuentas por intentos fallidos de autenticación.
- Control de acceso basado en roles y permisos.
- Protección de roles predefinidos.
- Exclusión de usuarios y roles deshabilitados del cálculo de permisos efectivos.
- Aplicación de políticas de autorización desde el backend.
- Cifrado de credenciales utilizadas por los componentes de monitoreo.
- Gestión y revocación de sesiones y tokens.
- Prevención del escalamiento de privilegios.
- Protección de la continuidad del acceso administrativo.
- Auditoría de operaciones de seguridad.

Estas estrategias forman parte del diseño de seguridad del sistema y serán incorporadas progresivamente durante su desarrollo.

## Base de datos

La persistencia de datos se basa en SQL Server, utilizando un modelo relacional organizado en esquemas independientes según las responsabilidades funcionales del sistema.

La definición y evolución de la base de datos se gestiona mediante SQL Server Database Project, permitiendo mantener sus objetos versionados junto con el código fuente.

El acceso a datos se realiza mediante ADO.NET, sin utilizar frameworks ORM, priorizando el control explícito sobre las consultas, las transacciones y el rendimiento de las operaciones.

### Estrategias de persistencia

- Organización de objetos mediante esquemas funcionales.
- Procedimientos almacenados para operaciones de persistencia y consulta.
- Inserción masiva de métricas mediante SqlBulkCopy.
- Integridad referencial mediante claves y restricciones.
- Optimización de consultas mediante índices.
- Almacenamiento de fechas y horas en UTC.
- Agregación y retención de métricas históricas.
- Gestión explícita de transacciones y concurrencia.
- Resolución de roles y permisos efectivos mediante consultas relacionales.

### Códigos de error

Los procedimientos almacenados utilizan códigos de error personalizados mediante la instrucción `THROW` de SQL Server.

Los códigos se organizan en rangos reservados por esquema, facilitando la identificación, clasificación y gestión de errores desde la capa de aplicación.

| Rango | Esquema | Responsabilidad |
|---|---|---|
| 50000 – 50999 | — | Pruebas y validaciones de base de datos |
| 51000 – 51999 | `monitoring` | Dispositivos, interfaces, grupos, ítems y triggers |
| 52000 – 52999 | `telemetry` | Métricas, tendencias y estados operativos |
| 53000 – 53999 | `events` | Eventos y gestión de problemas |
| 54000 – 54999 | `security` | Usuarios, roles, permisos y credenciales |
| 55000 – 55999 | `templates` | Plantillas de monitoreo |
| 56000 – 56999 | `distributed` | Agentes y proxies de monitoreo |
| 57000 – 57999 | `discovery` | Descubrimiento de dispositivos y servicios |
| 58000 – 58999 | `notifications` | Acciones, notificaciones y alertas |
| 59000 – 59999 | `topology` | Mapas, interfaces y topología de red |

Cada código identifica una condición de error específica y puede reutilizarse entre procedimientos almacenados cuando representa la misma condición.

## Estructura del repositorio

```text
Sentinel/
├── src/
│   ├── Sentinel.Domain/
│   ├── Sentinel.Application/
│   ├── Sentinel.Infrastructure/
│   ├── Sentinel.Engine/
│   ├── Sentinel.Contracts/
│   ├── Sentinel.Server/
│   ├── Sentinel.Agent/
│   ├── Sentinel.Api/
│   └── Sentinel.Web/
│
├── database/
│   └── Sentinel.Database/
│
├── tests/
├── docs/
├── deploy/
├── scripts/
│
├── .editorconfig
├── .gitattributes
├── .gitignore
├── README.md
└── Sentinel.slnx
```

## Roadmap

El desarrollo se plantea de forma incremental, mediante fases que abarcan desde la definición de la arquitectura hasta la distribución de una plataforma integral de monitoreo.

### 01 · Estructura y arquitectura

- Definición de la arquitectura del sistema.
- Selección de tecnologías.
- Creación de la solución y sus proyectos.
- Organización del repositorio.
- Inicialización del control de versiones.

### 02 · Modelo de dominio

- Implementación de las entidades principales.
- Definición de enumeraciones.
- Definición de relaciones entre entidades.
- Implementación de reglas y validaciones del dominio.

### 03 · Base de datos

- Definición del modelo relacional.
- Creación de esquemas y tablas.
- Implementación de claves y restricciones.
- Creación de índices.
- Implementación de procedimientos almacenados.
- Estrategias de almacenamiento de métricas.
- Implementación del modelo relacional RBAC.
- Inicialización de roles y permisos predefinidos.

### 04 · Aplicación e infraestructura

- Definición de interfaces y contratos.
- Implementación de repositorios mediante ADO.NET.
- Gestión de conexiones a SQL Server.
- Implementación de casos de uso.
- Persistencia masiva de métricas.
- Implementación de servicios de autenticación y autorización.
- Gestión segura de contraseñas y credenciales.

### 05 · Motor de monitoreo

- Planificador de comprobaciones.
- Ejecución concurrente de tareas.
- Implementación de monitoreo mediante ICMP.
- Recolección y procesamiento de métricas.
- Gestión del estado de las comprobaciones.
- Almacenamiento histórico.

### 06 · Detección de problemas

- Evaluación de triggers.
- Generación de eventos.
- Detección de problemas.
- Gestión de recuperación de problemas.
- Clasificación por niveles de severidad.

### 07 · API e interfaz web

- Desarrollo de la API REST.
- Implementación de autenticación y autorización.
- Aplicación de políticas de acceso basadas en permisos.
- Gestión de sesiones y tokens.
- Desarrollo de la interfaz Angular.
- Administración de usuarios, roles y permisos.
- Administración de dispositivos y grupos.
- Configuración de métricas y triggers.
- Visualización de métricas históricas.
- Dashboard de monitoreo.
- Actualizaciones en tiempo real mediante SignalR.

### 08 · Agente de monitoreo

- Definición del protocolo de comunicación.
- Comunicación segura entre agente y servidor.
- Recolección de métricas del sistema operativo.
- Monitoreo de CPU, memoria, disco y red.
- Implementación como servicio del sistema operativo.
- Compatibilidad con Windows y Linux.

### 09 · Funcionalidades avanzadas

- Monitoreo mediante SNMP.
- Monitoreo de servicios TCP y HTTP.
- Descubrimiento automático de dispositivos.
- Plantillas de monitoreo.
- Sistema de notificaciones.
- Mapas interactivos de red.
- Agregación y retención de métricas históricas.
- Monitoreo distribuido mediante proxies.
- Auditoría de operaciones administrativas y de seguridad.

### 10 · Calidad y distribución

- Pruebas unitarias y de integración.
- Pruebas de rendimiento y escalabilidad.
- Pruebas de autenticación y autorización.
- Optimización del motor de monitoreo.
- Revisión de seguridad.
- Documentación técnica.
- Integración y distribución continua.
- Automatización del despliegue.
- Publicación de la primera versión estable.

## Principios de desarrollo

- Separación de responsabilidades.
- Arquitectura modular y extensible.
- Independencia entre dominio e infraestructura.
- Acceso a datos mediante SQL y ADO.NET, sin ORM.
- Procesamiento asíncrono y concurrente.
- Optimización del almacenamiento de métricas.
- Seguridad por diseño.
- Principio de mínimo privilegio.
- Denegación de acceso por defecto.
- Mantenibilidad y desarrollo incremental.

## Estado del proyecto

Sentinel se encuentra en desarrollo activo. Su arquitectura, funcionalidades y decisiones técnicas podrán evolucionar durante las diferentes etapas del proyecto.