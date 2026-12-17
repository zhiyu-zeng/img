---
title: bishopfox-logo-grey
source: https://bishopfox.com/blog/pruebas-de-seguridad-en-snowflake-metodolog%C3%ADa-detecciones-controles
source_host: bishopfox.com
clip_date: 2026-12-17T08:40:30+08:00
trace_id: 7589bdfc-84b2-4327-8a61-cf3c429b6091
content_hash: 64e00a65cc676cd3a21ce19a5f93340fa9816e32fefbf8bd2a77e9ce9b13e910
status: synced
tags: []
series: null
feed_source: Bishop Fox
ai_summary: null
ai_summary_style: null
images_status:
  total: 2
  succeeded: 2
  failed_urls: []
notion_page_id: 43975244-d011-81fb-84e1-cfe71137a57a
ioc: null
---

> **
> 
> ##### TL;DR
> 
> **
> 
> -   **El compromiso.** Bishop Fox evaluó la seguridad de la cuenta de Snowflake de un cliente. Durante el trabajo descubrimos que los recursos públicos existentes estaban enfocados en la defensa (guías de threat-hunting, manuales de blue-team) o eran documentación del proveedor, con muy poco escrito para un evaluador de seguridad que aborda Snowflake desde afuera.
> -   **Lo** **que construimos.** Una metodología integral de pruebas de seguridad para Snowflake y un modelo de amenazas, mapeado a MITRE ATT&CK, con consultas de threat-hunting que sirven tanto para validación ofensiva como para monitoreo defensivo.
> -   **Lo** **que encontramos.** Las configuraciones predeterminadas de Snowflake son realmente sólidas. Las políticas de red, el control de acceso basado en roles y los límites de mínimo privilegio se activaron repetidamente durante las pruebas. La brecha no está en la plataforma; está en cómo los clientes la configuran.
> -   **Por qué lo publicamos.** La campaña de brechas de 2024 contra clientes de Snowflake dejó claro que las cuentas de clientes mal configuradas, y no la plataforma en sí, son el camino que toman los atacantes. Desde el principio, Juan y yo decidimos publicar esta guía en inglés y en español para que llegue a los administradores que defienden estos sistemas y sea accesible para la comunidad de ciberseguridad de habla hispana.

Una solicitud de acceso a Snowflake suele empezar con una buena razón. Un analista necesita datos de clientes para un reporte. Una aplicación necesita cargar registros nuevos durante la noche. Un administrador otorga los permisos, el reporte se ejecuta y el equipo sigue adelante. Seis meses después, el reporte todavía puede decirte si el analista tiene el acceso suficiente para hacer su trabajo. Pero dice muy poco sobre a qué más puede acceder ese analista, o si todavía necesita ese acceso.

Esa es la pregunta de fondo detrás de muchas de las evaluaciones que realizamos en los entornos de Snowflake de nuestros clientes. Si un atacante malicioso obtuviera las credenciales de Snowflake de un usuario, ¿qué datos podría leer? ¿Podría sacarlos de la cuenta? ¿Dónde lo detendrían los controles del cliente?

A menudo encontramos documentación detallada para administradores de Snowflake y guías de threat hunting para defensores que investigan actividad sospechosa. Sin embargo, encontramos menos material escrito para la persona que se sienta donde solemos estar nosotros: con un acceso que funciona y un cliente que pregunta hasta dónde llegaría. Por eso desarrollamos una metodología de pruebas y una guía de modelado de amenazas. Antes de entrar en eso, empecemos por entender los conceptos básicos de Snowflake.

## ¿Qué es Snowflake?

Snowflake es una plataforma de datos nativa de la nube que ofrece almacenamiento de datos (data warehousing), data lakes, uso compartido de datos y analítica como un software-as-a-service(SaaS) o software como servició, administrado sobre AWS, Azure y Google Cloud. Su arquitectura separa el almacenamiento del cómputo: los datos residen en almacenamiento de objetos en la nube, mientras que *virtual warehouses* independientes se encargan de la ejecución de consultas, y el acceso se gobierna mediante un modelo jerárquico de control de acceso basado en roles (RBAC) con soporte de primer nivel para políticas de red, enmascaramiento y seguridad a nivel de fila. Debido a que Snowflake almacena habitualmente PII a escala empresarial, datos financieros, telemetría y conjuntos de características de ML, una sola cuenta de cliente suele representar una de las concentraciones de datos de mayor valor como objetivo único en el entorno de ese cliente.

## Cómo funciona Snowflake

Cuatro aspectos de la arquitectura de Snowflake nos dan pauta a entender qué podemos probar cuando tenemos credenciales por parte de nuestro cliente:

1.  **La cuenta como límite de confianza.** Una cuenta de Snowflake es el elemento que delimita las relaciones de confianza y es creado por cliente. Todo — usuarios, roles, warehouses, bases de datos y shares — viven dentro de ella. Esta es la línea de responsabilidad compartida: Snowflake Inc. asegura la plataforma; el cliente asegura la cuenta.
2.  **Separación** **de almacenamiento y cómputo.** Los datos se almacenan en un almacenamiento de objetos en la nube administrado; los *virtual warehouses* son los clústeres de cómputo que ejecutan las consultas contra esos datos. Los warehouses pueden crearse, suspenderse y escalarse de forma independiente. Desde una perspectiva de seguridad, lo que importa para la autorización es la identidad de cómputo (el rol propietario del warehouse), no la identidad de almacenamiento.
3.  **Control de** **acceso basado en roles, jerárquico.** Los privilegios se otorgan a roles. Los roles se otorgan a usuarios (y a otros roles). `ACCOUNTADMIN`, `SECURITYADMIN`, `USERADMIN`, `SYSADMIN` y `PUBLIC` son roles integrados; los roles personalizados heredan a través de cadenas de otorgamiento (grant chains). Los roles personalizados con privilegios excesivos y los otorgamientos demasiado amplios a PUBLIC son patrones de configuración incorrecta comunes.
4.  **Métodos** **de autenticación.** Snowflake admite autenticación con usuario y contraseña, MFA, SSO mediante SAML, aprovisionamiento con SCIM, autenticación por par de claves (key-pair) y OAuth. La campaña del 2024 contra clientes de Snowflake aprovechó cuentas que usaban solo contraseña, sin MFA y sin política de red: la configuración que quedaba si no se aplicaba nada de forma activa. Snowflake empezó a eliminar gradualmente la autenticación solo con contraseña en septiembre del 2025 y completó el bloqueo de la [Fase 3 entre](https://docs.snowflake.com/en/user-guide/security-mfa-rollout) agosto y octubre del 2026. Con esto, el riesgo residual actual pasa de "MFA no habilitado" a "proliferación<existencia> de claves de cuentas de servicio (sprawl) sin ser rastreadas por administradores, errores de configuración en los claims de SSO y brechas en las políticas de red para sesiones de administrador", que es la superficie de ataque que se evalúa a continuación.

*External identities pass through authentication, network policies, RBAC and virtual warehouses to reach databases and internal stages. Partner data shares bypass that path. COPY INTO to external stages is the exfiltration pivot. External Partner Shares Human Users Service Accounts Snowflake Account — customer trust boundary Authentication password / MFA / SSO key-pair / OAuth Network Policies Hierarchical RBAC ACCOUNTADMIN · SECURITYADMIN SYSADMIN · USERADMIN PUBLIC Virtual Warehouses Databases / Schemas / Tables \+ Masking · Row Policies Internal Stages External Stages S3 · GCS · Azure Blob UI / JDBC / ODBC key-pair / OAuth Data Share COPY INTO · exfiltration pivot External identities pass through authentication, network policies, RBAC and virtual warehouses to reach databases and internal stages. Partner data shares bypass that path. COPY INTO to external stages is the exfiltration pivot. External Partner Shares Human Users Service Accounts Snowflake Account — customer trust boundary Authentication password / MFA / SSO key-pair / OAuth Network Policies Hierarchical RBAC ACCOUNTADMIN · SECURITYADMIN SYSADMIN · USERADMIN PUBLIC Virtual Warehouses Databases / Schemas / Tables \+ Masking · Row Policies Internal Stages External Stages S3 · GCS · Azure Blob UI / JDBC / ODBC key-pair / OAuth Data Share COPY INTO · exfiltration pivot*

*Figura* 1 — Límite de confianza de la cuenta de Snowflake.

## Por qué importa la seguridad de Snowflake

Cuando alguien intenta iniciar sesión en una cuenta de Snowflake, los requisitos de autenticación y las políticas de red determinan si puede conectarse. Una vez conectado, los privilegios disponibles para ese usuario determinan a qué datos puede acceder y qué puede hacer con ellos. Como las empresas guardan tantos datos en su tenant de Snowflake, este es un objetivo de alto valor. La distinción se volvió especialmente importante en 2024, cuando los atacantes comenzaron a iniciar sesión en cuentas de clientes de Snowflake con credenciales robadas.

La campaña de brechas de 2024 contra clientes de Snowflake es el ejemplo reciente más claro. El actor de amenazas UNC5537, rastreado por Mandiant, utilizó credenciales recolectadas de registros de infostealers para autenticarse en cuentas de clientes de Snowflake y luego exfiltró datos a gran escala. La campaña afectó a cientos de organizaciones — AT&T, Ticketmaster/Live Nation, Santander y Advance Auto Parts entre quienes divulgaron públicamente brechas relacionadas. El factor común no fue una vulnerabilidad de la plataforma Snowflake: fueron cuentas de clientes configuradas sin MFA y sin políticas de red, contra las cuales las credenciales robadas permitieron a los atacantes explotar esta configuración vulnerable.

1.  01
    
    Infostealer-infected developer / contractor laptop
    
    VidarRISEPROLummaC2
    
2.  02
    
    Stealer logs listed on underground forums
    
3.  03
    
    UNC5537 harvests Snowflake credentials
    
4.  04
    
    Snowflake account: password-only
    
    No MFANo network policy
    
5.  05
    
    Mass data unload
    
    `COPY INTO` external stage
    
6.  06
    
    Extortion / resale: ~165 tenants affected
    
    AT&TTicketmasterSantanderAdvance Auto Partset al.
    

Cadena de ataque de UNC5537, 2024

*Figura* 2 — Cadena de ataque de UNC5537. Credenciales recolectadas por infostealer → inicio de sesión monofactorial en Snowflake → descarga masiva. Fuente: unc5537-killchain.mmd.

## Lo que encontramosen ambientes reales

Cuando las configuraciones predeterminadas de la plataforma Snowflake son creadas de forma correcta son consistentemente efectivas:

-   **Las** **políticas de red funcionaron.** Una caída constante de un cliente VPN es con una dirección IP fuera del rango permitido es un recordatorio constante; el acceso se denegó correctamente. Sin oráculo de mensajes de error, sin fallas parciales — solo rechazo.
-   **La** **exfiltración masiva y la manipulación del cifrado no fueron triviales.** Como usuario de prueba estándar, no podemos llegar a las primitivas que un atacante necesitaría sin una escalada administrativa.
-   **Los otorgamientos de roles eran realmente estrictos.** Con frecuencia contactamos al administrador de Snowflake de nuestro clientes para ejecutar comandos que quedaban fuera de los roles que se nos habían otorgado. Eso es poco común — muchas plataformas se entregan con roles predeterminados sobre-otorgados. Snowflake no.
-   **El modelo de** **zero-trust es estructural, no cosmético.** Los roles predeterminados y los administrados de nuestros clientes tienensolo los permisos necesarios para sus actividades previstas. Este es el tipo de higiene de configuración que hace fracasar otros compromisos.

Sin embargo, ¿qué pasa y qué vemos cuando Snowflake no está bien configurado con sus valores predeterminados? Eso es solo un proyecto. Si ampliamos la mirada a todos los que hemos realizado, vemos que las mismas pocas fallas aparecen una y otra vez:

-   Roles personalizados que acumulan permisos con el tiempo. Nadie recuerda por qué `SALES_ANALYST` tiene `CREATE STAGE`.
-   Políticas de red configuradas para la cuenta pero que no se aplican a las sesiones de `ACCOUNTADMIN`.
-   Stages externos que apuntan a buckets de S3 en cuentas que ya nadie reconoce.
-   Usuarios de servicio que sobrevivieron a las personas que los crearon, y que siguen funcionando con autenticación por contraseña y con un rol que nadie ha revisado en dos años.
-   Permisos otorgados a PUBLIC que alguien agregó “temporalmente” hace tres años para depurar una vista compartida, y que dejaron esa vista efectivamente legible para cualquiera dentro de la cuenta.

## Prevención, Detección y Mitigación

Los siguientes controles son los que recomendamos y verificamos en cualquier ambiente de Snowflake. La mayoría están disponibles en el producto; ninguno se aplica de forma predeterminada a nivel de toda la cuenta.

### Autenticación

-   **Exigir** **MFA en las tres rutas de autenticación — local, SSO-federada y de servicio.** El despliegue de la Fase 3 de Snowflake (2026) bloquea el inicio de sesión solo-contraseña a nivel de plataforma, pero los usuarios SSO heredan el MFA de la aserción del IdP (verificar en Okta / Entra / Ping) y los usuarios de tipo SERVICE deben usar key-pair o OAuth, nunca contraseña.
-   Usar SSO / SCIM para la gestión del ciclo de vida — los usuarios locales obsoletos son uno de los hallazgos más comunes.
-   Usar autenticación por par de claves (key-pair) para las cuentas de servicio, rotar las claves y acotar estrictamente los roles de las cuentas de servicio.

### Políticas de red

-   Aplicar políticas de red a nivel de cuenta **y** a nivel de usuario. El nivel de cuenta por sí solo no es suficiente para roles de alto privilegio.
-   Usar Snowflake PrivateLink (AWS PrivateLink / Azure Private Link) donde el patrón de tráfico lo permita — esto elimina por completo el endpoint público de esa cuenta.

### Diseño de roles

-   `ACCOUNTADMIN` y `SECURITYADMIN` deben tener un número mínimo de usuarios, cada uno con MFA, y no deben usarse para el trabajo diario.
-   Los roles personalizados deben seguir el mínimo privilegio. Los otorgamientos a PUBLIC deben auditarse de forma programada — PUBLIC se otorga automáticamente a todos losusuarios.
-   Separar la identidad humana del rol usado para acciones elevadas — cambio de rol (role switching) en lugar de acumulación de roles.

### Controles de exfiltración de datos

-   Restringir `CREATE STAGE`, y en especial los external stages no administrados. Un stage controlado por el atacante es el punto de apoyo para la exfiltración.
-   Monitorear las sentencias COPY INTO <location> con `ACCESS_HISTORY`.
-   Aplicar masking policies y row-access policies para las clases de datos regulados, de modo que incluso un rol comprometido quede limitado.

### Consultas de monitoreo

[La guía](https://bishopfox.com/resources/snowflake-security-testing-guide) incluye docenas de estas consultas; aquí presentamos cuatro en las que nos apoyamos primero al realizar evaluaciones de Snowflake, todas ejecutadas contra las vistas de `SNOWFLAKE.ACCOUNT_USAGE`.

**1.** **Inicios de sesión solo con contraseña — el IoC de UNC5537.** Muestra todos los inicios de sesión interactivos exitosos que usaron una contraseña sin segundo factor. En 2024 esto fue toda la campaña. Ejecútala semanalmente.

```sql
SELECT user_name, client_ip, reported_client_type, event_timestamp 
FROM snowflake.account_usage.login_history 
WHERE is_success = 'YES' 
  AND first_authentication_factor = 'PASSWORD' 
  AND second_authentication_factor IS NULL 
  AND event_timestamp >= DATEADD('day', -30, CURRENT_TIMESTAMP()) 
ORDER BY event_timestamp DESC;
```

**2\. COPY INTO** **hacia destinos externos — el IoC de exfiltración.** Marca cualquier COPY INTO cuyo destino parezca una URL que no es de Snowflake. Detecta la exfiltración mediante external stages y muchos endpoints de datos directos a S3/GCS/Azure.

```sql
SELECT user_name, role_name, query_text, start_time, rows_unloaded 
FROM snowflake.account_usage.query_history 
WHERE CONTAINS(query_text, 'COPY INTO') 
  AND ( 
       CONTAINS(query_text, 's3://') 
    OR CONTAINS(query_text, 'gcs://') 
    OR CONTAINS(query_text, 'azure://') 
    OR CONTAINS(query_text, 'http') 
  ) 
  AND start_time >= DATEADD('day', -90, CURRENT_TIMESTAMP()) 
ORDER BY start_time DESC;
```

**3\. Rutas de** **escalada hacia `ACCOUNTADMIN` / `SECURITYADMIN` / `SYSADMIN`.** Recorre los otorgamientos de rol a rol para encontrar cualquier rol que, directamente o a través de un salto, llegue a un rol de administrador. Ejecutada regularmente, es la forma más económica de detectar desviaciones en el RBAC.

```sql
SELECT 
    r1.grantee_name AS receiving_role, 
    r1.name         AS granted_role, 
    r2.name         AS ultimate_admin_role 
FROM snowflake.account_usage.grants_to_roles r1 
JOIN snowflake.account_usage.grants_to_roles r2 
  ON r1.name = r2.grantee_name 
WHERE r2.name IN ('ACCOUNTADMIN', 'SECURITYADMIN', 'SYSADMIN') 
  AND r1.privilege = 'USAGE' 
  AND r2.privilege = 'USAGE' 
  AND r1.deleted_on IS NULL 
  AND r2.deleted_on IS NULL; 
```

****4.** Usuarios sin MFA que aún inician sesión (riesgo residual post-MFA obligatorio).**

```sql
SELECT name, 
       type, 
       has_mfa, 
       default_role, 
       last_success_login, 
       DATEDIFF('day', last_success_login, CURRENT_TIMESTAMP()) AS days_since_login 
FROM snowflake.account_usage.users 
WHERE deleted_on IS NULL 
  AND disabled = 'false' 
  AND has_mfa = 'false' 
  AND last_success_login >= DATEADD('day', -30, CURRENT_TIMESTAMP()) 
ORDER BY last_success_login DESC;
```

[La guía completa](https://bishopfox.com/resources/snowflake-security-testing-guide) incluye consultas para la revisión de métodos de autenticación, detección de fuerza bruta (ATT&CK T1110), patrones de inicio de sesión con IP anómala / GeoIP, revisión de políticas de contraseñas, brechas de cobertura en políticas de red, auditoría de URLs de external stages, revisión del historial de transferencia de datos y detección de persistencia en otorgamientos de roles de administrador, entre otras. Las tablas adicionales cubiertas incluyen `SESSIONS` (sesiones de larga duración o de cliente inusual), `ACCESS_HISTORY` (qué roles tocaron qué objetos), `DATA_TRANSFER_HISTORY` y `EXTERNAL_ACCESS_HISTORY`.

### Lo que vemos en proyectos reales

Algunos de los problemas que vemos en las evaluaciones de Snowflake son:

1.  **Roles** **personalizados que acumularon otorgamientos con el tiempo.** Nadie recuerda por qué `SALES_ANALYST` tiene `CREATE STAGE`.
2.  **Políticas de red** **configuradas para la cuenta, pero no aplicadas en las sesiones con alcance de `ACCOUNTADMIN`.**
3.  **External stages** **que apuntan a buckets de S3 en cuentas que ya nadie reconoce.**
4.  **Cuentas de** **servicio que sobrevivieron a los humanos que las crearon, aún usando autenticación con contraseña y con un rol que no se ha revisado en dos años.”** Encaja como el patrón de riesgo residual post-MFA obligatorio.
5.  ****Permisos** otorgados a PUBLIC que alguien añadió ‘temporalmente’ hace tres años para depurar una vista compartida, y que en la práctica dejaron esa vista legible para cualquiera dentro de la cuenta.**

## ¿Cómo usar la guía de Pruebas de Snowflake?

Los administradores de seguridad de Snowflake pueden usar la siguiente tabla para evaluar qué permite un rol de Snowflake y si sus privilegios corresponden a su propósito de negocio. Los defensores pueden usar los mismos escenarios para evaluar qué registra Snowflake y si su monitoreo alertaría sobre actividad que amerite una investigación.

Por ejemplo, un administrador puede identificar qué tablas y vistas puede descubrir un rol de analista y verificar cuáles puede leer. Un defensor puede revisar el historial de consultas de Snowflake para esa misma actividad y considerar si encaja con el trabajo habitual de reportes del analista. La tabla siguiente asocia cada caso de uso con un objetivo de evaluación y una verificación defensiva correspondiente, desde la selección de escenarios durante el modelado de amenazas hasta la identificación de brechas en la detección.

|     |     |     |
| --- | --- | --- |
| **Caso de uso** | **Lector ofensivo** | **Lector defensivo** |
| Modelado de amenazas de una cuenta de Snowflake | Mapear rutas de ataque para delimitar el alcance del compromiso | Construir monitoreo de referencia, priorizar controles |
| Enumeración | Recolectar objetos accesibles con roles de mínimo privilegio | Detectar la misma enumeración en `QUERY_HISTORY` |
| Escalada de privilegios | Abusar de cadenas de otorgamiento y patrones de activación de roles | Alertar ante cambios inesperados en otorgamientos |
| Exfiltración | Probar COPY INTO hacia un stage controlado por el atacante | Detectar cambios en stages y descargas masivas |
| Persistencia | Crear tareas programadas / stored procedures | Auditar la creación de tareas y procedimientos |
| Evasión de detección | Entender qué acciones se registran y cuáles no | Cerrar las brechas de registro |

## Reflexiones finales

Una evaluación de Snowflake establece a qué puede acceder un rol en el momento de la prueba. Un nuevo permiso puede cambiar esa respuesta al día siguiente. Al programar consultas seleccionadas de la guía, los administradores pueden comparar los permisos actuales con la línea base de la evaluación, mientras que los defensores pueden revisar inicios de sesión y transferencias de datos inusuales en busca de posibles indicadores de compromiso. Un cambio puede ser esperado, pero detectarlo a tiempo le da al equipo la oportunidad de confirmar por qué se hizo y si todavía responde a una necesidad del negocio.

[La guía](https://bishopfox.com/resources/snowflake-security-testing-guide) se basa en investigaciones de threat hunting que otros profesionales han compartido públicamente. Publicarla en inglés y en español continúa esa tradición y da a más evaluadores, administradores y defensores acceso a una metodología que pueden adaptar a sus propios entornos de Snowflake.

Obtén la metodología completa, los documentos MITRE y las consultas de rastreo en [la Guía de Pruebas de Seguridad de Snowflake](https://bishopfox.com/resources/snowflake-security-testing-guide), y aprende cómo el equipo de [Pruebas de Penetración en la nube de Bishop Fox](https://bishopfox.com/services/penetration-testing-services/cloud-penetration-testing) encuentra los vectores de ataque que el robo de credenciales podría habilitar.

![Bfx25 Juan Jasso](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/91eaa3100046c090.png)

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/09/a10729e6ade629c7.svg)

Subscribe to our blog

Be first to learn about latest tools, advisories, and findings.
