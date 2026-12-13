
# Sentinel

Sentinel es un software de código abierto orientado al monitoreo de redes, dispositivos y sistemas informáticos.

El proyecto tiene como objetivo desarrollar una plataforma centralizada capaz de supervisar la disponibilidad, el rendimiento y el estado operativo de diferentes dispositivos, mediante la recolección de métricas, la evaluación de condiciones y la detección automática de problemas.

Su desarrollo está inspirado en plataformas de monitoreo como Zabbix, buscando construir una solución modular, extensible y escalable utilizando el ecosistema .NET.

> Actualmente, Sentinel se encuentra en una etapa inicial de desarrollo.

## Objetivos

- Monitorear dispositivos y servicios de red.
- Recolectar y almacenar métricas de forma periódica.
- Detectar problemas mediante reglas configurables.
- Visualizar métricas históricas y estados operativos.
- Implementar notificaciones y alertas automáticas.
- Incorporar agentes de monitoreo para diferentes sistemas operativos.
- Desarrollar herramientas de descubrimiento y visualización de redes.

## Tecnologías

| Tecnología | Propósito |
|---|---|
| C# / .NET 10 | Desarrollo del núcleo del sistema |
| ASP.NET Core | API REST |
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
├── .gitignore
├── README.md
└── Sentinel.slnx
```

## Roadmap

El desarrollo se realizará de forma incremental, priorizando inicialmente la construcción de un núcleo funcional de monitoreo.

### Fase 01 — Estructura y arquitectura

- [x] Definición de la arquitectura del sistema.
- [x] Selección de tecnologías.
- [x] Creación de la solución y sus proyectos.
- [x] Organización del repositorio.
- [x] Inicialización del control de versiones.

### Fase 02 — Modelo de dominio

- [ ] Implementación de las entidades principales.
- [ ] Definición de enumeraciones.
- [ ] Definición de relaciones entre entidades.
- [ ] Implementación de reglas y validaciones del dominio.

### Fase 03 — Base de datos

- [ ] Definición del modelo relacional.
- [ ] Creación de esquemas y tablas.
- [ ] Implementación de claves y restricciones.
- [ ] Creación de índices.
- [ ] Implementación de procedimientos almacenados.
- [ ] Estrategias de almacenamiento de métricas.

### Fase 04 — Aplicación e infraestructura

- [ ] Definición de interfaces y contratos.
- [ ] Implementación de repositorios mediante ADO.NET.
- [ ] Gestión de conexiones a SQL Server.
- [ ] Implementación de casos de uso.
- [ ] Persistencia masiva de métricas.

### Fase 05 — Motor de monitoreo

- [ ] Planificador de comprobaciones.
- [ ] Ejecución concurrente de tareas.
- [ ] Implementación de monitoreo mediante ICMP.
- [ ] Recolección y procesamiento de métricas.
- [ ] Gestión del estado de las comprobaciones.
- [ ] Almacenamiento histórico.

### Fase 06 — Detección de problemas

- [ ] Evaluación de triggers.
- [ ] Generación de eventos.
- [ ] Detección de problemas.
- [ ] Gestión de recuperación de problemas.
- [ ] Clasificación por niveles de severidad.

### Fase 07 — API e interfaz web

- [ ] Desarrollo de la API REST.
- [ ] Implementación de autenticación y autorización.
- [ ] Desarrollo de la interfaz Angular.
- [ ] Administración de dispositivos y grupos.
- [ ] Configuración de métricas y triggers.
- [ ] Visualización de métricas históricas.
- [ ] Dashboard de monitoreo.
- [ ] Actualizaciones en tiempo real mediante SignalR.

### Fase 08 — Agente de monitoreo

- [ ] Definición del protocolo de comunicación.
- [ ] Comunicación segura entre agente y servidor.
- [ ] Recolección de métricas del sistema operativo.
- [ ] Monitoreo de CPU, memoria, disco y red.
- [ ] Implementación como servicio del sistema operativo.
- [ ] Compatibilidad con Windows y Linux.

### Fase 09 — Funcionalidades avanzadas

- [ ] Monitoreo mediante SNMP.
- [ ] Monitoreo de servicios TCP y HTTP.
- [ ] Descubrimiento automático de dispositivos.
- [ ] Plantillas de monitoreo.
- [ ] Sistema de notificaciones.
- [ ] Mapas interactivos de red.
- [ ] Agregación y retención de métricas históricas.
- [ ] Monitoreo distribuido mediante proxies.

### Fase 10 — Calidad y distribución

- [ ] Pruebas unitarias y de integración.
- [ ] Pruebas de rendimiento y escalabilidad.
- [ ] Optimización del motor de monitoreo.
- [ ] Revisión de seguridad.
- [ ] Documentación técnica.
- [ ] Integración y distribución continua.
- [ ] Automatización del despliegue.
- [ ] Publicación de la primera versión estable.

## Principios de desarrollo

- Separación de responsabilidades.
- Arquitectura modular y extensible.
- Independencia entre dominio e infraestructura.
- Acceso a datos mediante SQL y ADO.NET, sin ORM.
- Procesamiento asíncrono y concurrente.
- Optimización del almacenamiento de métricas.
- Seguridad y mantenibilidad.
- Desarrollo incremental.

## Estado del proyecto

Sentinel se encuentra actualmente en desarrollo activo. Su arquitectura, funcionalidades y decisiones técnicas podrán evolucionar durante las diferentes etapas del proyecto.
