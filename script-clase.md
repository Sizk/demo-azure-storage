# Script de Clase — Azure Storage
**Módulo 3 · Clase 4: Azure Storage & Azure Compute** *(parte de Storage)*
**Duración total: 60 min · 45 min teoría + 15 min demo**
**Nivel: principiante / principiante-intermedio**

> ✅ Datos verificados contra documentación oficial — Microsoft Learn y `hashicorp/terraform-provider-azurerm`. URLs al final de cada bloque.

---

## 📖 Cómo está organizado este documento

Cada bloque sigue siempre la misma estructura:

1. **¿Qué es?** — explicación en una frase.
2. **Analogía** — comparación con algo del día a día.
3. **Ejemplo concreto** — cuándo lo usaríamos en una empresa real.
4. **📌 Idea clave** — lo que sí o sí hay que retener.
5. **⚠️ Cuidado** — el típico fallo o malentendido a evitar.
6. **Fuente oficial** — para quien quiera profundizar.

---

## 🧰 Glosario rápido (aclarar si surge)

| Término | Significado en una frase |
|---|---|
| **Region** | Una zona geográfica de Azure (ej. `swedencentral` = Suecia, datacenter cerca de Estocolmo). Un conjunto de datacenters. |
| **Availability Zone (AZ)** | Un datacenter físico **independiente** dentro de una región. Una región tiene varias AZ. |
| **Datacenter** | Un edificio lleno de servidores. Si se cae uno (incendio, inundación), el resto sigue funcionando. |
| **Region pair** | Cada región Azure tiene una región "hermana" lejana (ej. North Europe ↔ West Europe) para desastres. |
| **SLA** | *Service Level Agreement*. Promesa contractual de Azure (ej. "estará disponible el 99,9% del tiempo"). |
| **Durabilidad** | Probabilidad de **NO perder** un dato. Distinto de disponibilidad. Más adelante con números. |
| **Disponibilidad** | Porcentaje de tiempo que el servicio está accesible (ej. 99,9% = ~9 h fuera al año). |
| **Síncrono** | "Te espero hasta que confirmes". Más lento pero garantizado. |
| **Asíncrono** | "Te lo mando y sigo a lo mío". Más rápido pero puede haber retraso. |
| **IOPS** | *Input/Output Operations Per Second*. Cuántas lecturas/escrituras por segundo aguanta un disco. |
| **Throughput** | Cuántos megabytes por segundo (MiB/s) puede mover. IOPS × tamaño = throughput. |
| **Latencia** | Tiempo desde que pides un dato hasta que llega. Cuanto menor, mejor. |
| **lift & shift** | Mover una aplicación tal cual a la nube, sin reescribirla. La forma más rápida (y simple) de migrar. |
| **VDI** | *Virtual Desktop Infrastructure*. Escritorios Windows en la nube (ej. Azure Virtual Desktop). |
| **HPC** | *High-Performance Computing*. Supercomputación para simulación, IA, genómica, etc. |
| **SMB / NFS** | Protocolos de "carpeta compartida en red". SMB es el clásico de Windows, NFS el de Unix/Linux. |
| **FQDN** | *Fully Qualified Domain Name*. La URL completa, ej. `micuenta.blob.core.windows.net`. |

---

## 🗺️ Plan visual de la clase

```
┌─ TEORÍA (45 min) ──────────────────────────────────────────┐
│  0:00   Apertura                            [Slide 2]      │
│  0:01   ¿Qué es Azure Storage?              [Slide 3]      │
│  0:04   Replicación LRS / ZRS               [Slide 4-5]    │
│  0:11   Replicación GRS / RA-GRS            [Slide 6]      │
│  0:16   Replicación GZRS / RA-GZRS          [Slide 7]      │
│  0:21   Tipos de Cuentas (GPv2 / Premium)   [Slide 8]      │
│  0:24   Tipos de Storage (Blobs/...)        [Slide 9]      │
│  0:34   Azure Files (SMB / NFS / Tiers)     [Slide 10]     │
│  0:39   Azure Files Performance             [Slide 11]     │
│  0:42   Azure NetApp Files                  [Slide 12-13]  │
│  0:43   Migraciones de datos                [Slide 14]     │
│  0:44   Resumen + transición a la demo                     │
├─ DEMO (15 min) ────────────────────────────────────────────┤
│  0:45   Despliegue Terraform ya hecho — overview           │
│  0:47   Blob: upload + tier Hot→Cool + SAS URL             │
│  0:52   Files: SSH a la VM, ver el share montado           │
│  0:55   Queue: poner un mensaje y leerlo                   │
│  0:57   Table: insertar y consultar entidad                │
│  0:58   Lifecycle policy en el portal                      │
│  1:00   Limpieza (terraform destroy)                       │
└────────────────────────────────────────────────────────────┘
```

---

# TEORÍA (45 min)

---

## 0:00 — Apertura · 1 min · Slide 2 (Índice)

> Buenas tardes. Hoy seguimos con el **Módulo 3 de Azure**. Acabamos de ver Networking y hoy entramos en uno de los servicios más fundamentales de cualquier nube: **el almacenamiento**.
>
> Si miráis el índice, hoy estamos en la **Clase 4 — Azure Storage**, y al final pasaremos a Compute. La sesión la dedicamos casi entera a Storage. Cerramos con una demo de 15 minutos donde vais a ver los cuatro servicios funcionando en directo desde Terraform y la línea de comandos.

---

## 0:01 — ¿Qué es Azure Storage? · 3 min · Slide 3

### ¿Qué es?

Azure Storage es **el servicio de almacenamiento gestionado** de Azure. *"Gestionado"* significa que Microsoft se encarga de los discos, backups, replicación y mantenimiento — vosotros solo guardáis y recuperáis datos.

### Analogía

Pensad en una **Storage Account** como en una **caja fuerte de un banco**:

- Tiene un **nombre único** que la identifica en todo el mundo (`micaja123.blob.core.windows.net`).
- Dentro de la caja fuerte hay **cuatro compartimentos** distintos:

| Compartimento | Para qué sirve | Como un… |
|---|---|---|
| **Blobs** | Ficheros sueltos (fotos, vídeos, PDFs, backups) | Disco duro online |
| **Files** | Carpetas compartidas en red | Servidor de ficheros de la oficina |
| **Queues** | Cola de mensajes entre programas | Buzón de tareas pendientes |
| **Tables** | Datos en filas tipo Excel | Una hoja de cálculo muy básica |

### 📌 Idea clave

La Storage Account **no es un tipo de almacenamiento**. Es **el paraguas administrativo** que agrupa los cuatro servicios bajo un mismo nombre, región, replicación y configuración de seguridad.

### ⚠️ Cuidado

El nombre debe ser **único en todo Azure** (no solo en tu cuenta), entre **3-24 caracteres**, solo **minúsculas y números**. Si elegís un nombre que ya existe, falla la creación.

❓ ¿Alguien recuerda otro servicio de Azure cuyo nombre tenga que ser único globalmente?
*(App Service, Key Vault, AKS DNS prefix, SQL Server… cualquier servicio expuesto con URL pública).*

📚 **Fuente oficial**: https://learn.microsoft.com/en-us/azure/storage/common/storage-account-overview#storage-account-name

---

## 0:04 — Replicación · LRS y ZRS · 7 min · Slides 4-5

### ¿Por qué hablar de replicación?

Cuando guardáis algo en Azure Storage, **lo primero** que Azure os pregunta es: *"¿cuántas copias quieres que haga, y dónde?"*. Esa decisión condiciona el SLA, el coste y la resistencia ante fallos durante toda la vida del servicio.

### Analogía

Imaginad que tenéis una **fotografía valiosa**:

- ¿La guardáis en **un solo cajón** de casa?
- ¿O en **tres cajones distintos** de la misma casa?
- ¿O en **tres casas distintas** del mismo barrio?
- ¿O en **una casa en Madrid y otra copia en Lisboa**, por si pasa algo grave?

Azure Storage te da exactamente esas opciones, pero con servidores en lugar de cajones. Vamos a ver las **6 opciones**, de menor a mayor protección.

### LRS — Locally Redundant Storage *(slide 4)*

> **3 copias síncronas dentro del mismo datacenter** (mismo edificio).

- Es la opción **más barata**.
- Te protege contra: fallo de disco, fallo de servidor, fallo de rack (armario).
- **NO te protege** si el datacenter entero se cae (incendio, inundación).

**Durabilidad oficial: ≥ 11 nueves al año (99,999999999%).** Esto significa: si guardas **10 millones de ficheros**, en un año **se pierde menos de 1 fichero** estadísticamente. En la práctica: nunca.

**Cuándo usarla**: dev/test, datos que se pueden regenerar (cachés, copias temporales).

### ZRS — Zone-Redundant Storage *(slide 5)*

> **3 copias síncronas en 3 (o más) Availability Zones** distintas de la misma región.

Recordad la Clase 1: cada **Availability Zone** es un datacenter físicamente independiente con su propia red, electricidad y refrigeración.

- Coste: un poco más caro que LRS.
- Te protege contra: **fallo de un datacenter entero**.

**Durabilidad oficial: ≥ 12 nueves al año.**

### 📌 Idea clave

| | LRS | ZRS |
|---|---|---|
| **Dónde están las copias** | 1 datacenter (1 edificio) | 3 datacenters (3 edificios) |
| **Si se cae 1 edificio** | ❌ Perdéis acceso | ✅ Seguís funcionando |
| **Coste** | Más barato | Algo más caro |
| **Recomendación Microsoft** | Solo dev/test | **Mínimo para producción** |

❓ ¿Recordáis qué regiones tienen 3 AZ disponibles?
*(West Europe, North Europe, Spain Central, France Central, UK South, East US… la mayoría de las "regiones recomendadas").*

📚 **Fuente**: https://learn.microsoft.com/en-us/azure/storage/common/storage-redundancy

---

## 0:11 — Replicación · GRS y RA-GRS · 5 min · Slide 6

### ¿Y si se cae una región entera?

LRS y ZRS protegen **dentro de una región**. Pero ¿qué pasa si se cae **toda la región** (catástrofe natural, ataque, error humano grave)? Ahí entran las opciones **geo-redundantes** (GRS).

Microsoft tiene **regiones emparejadas**: cada región tiene una "hermana" a cientos de kilómetros (ejemplo: North Europe ↔ West Europe). Las opciones GRS copian a la región hermana automáticamente.

### GRS — Geo-Redundant Storage

> **6 copias en total**: 3 síncronas en la región principal (LRS) + 3 asíncronas en la región hermana.

⏰ **Síncrono vs asíncrono — importante**:
- **Síncrono** (dentro de la región principal): "espero a que las 3 copias estén escritas antes de decirte OK". Sin pérdida posible.
- **Asíncrono** (entre regiones): "te confirmo OK cuando la copia local está hecha; la copia remota la hago después". Puede haber un retraso de **segundos o minutos** (Microsoft garantiza ≤ 15 min de retraso para Block Blobs).

### ⚠️ Cuidado: GRS NO es lectura desde la región hermana

En GRS, la región secundaria **no se puede leer ni escribir**. Está dormida, lista por si la principal se cae. Solo se "despierta" haciendo un *failover* (manual o automático). Es **un seguro**, no un servicio activo.

### RA-GRS — Read-Access GRS

> Igual que GRS, pero **la región hermana sí está accesible para LECTURA** en cualquier momento.

Esto desbloquea dos casos prácticos:

**1. Distribuir lectura geográficamente**
> Tenéis usuarios en Madrid y en São Paulo. La región principal está en `spaincentral` (Madrid). Si activáis RA-GRS con secundaria en `brazilsouth`, los usuarios de Brasil leen de su endpoint local — más rápido.

**2. Comprobar que la réplica está al día**
> Sin esperar un desastre, podéis verificar que la copia secundaria refleja los datos actuales.

El endpoint secundario añade `-secondary` al nombre:
```
Principal:    micuenta.blob.core.windows.net
Secundario:   micuenta-secondary.blob.core.windows.net
```

### 📌 Idea clave

> **Durabilidad GRS y RA-GRS: ≥ 16 nueves al año.** Eso es prácticamente imposible de perder un dato — más nueves que la durabilidad de un edificio físico.

❓ Si tenéis una app en Madrid con usuarios en Brasil, ¿qué replicación usaríais?
*(RA-GRS con primary `spaincentral` y secondary `brazilsouth`).*

---

## 0:16 — Replicación · GZRS y RA-GZRS · 5 min · Slide 7

### Combinando lo mejor: GZRS

GZRS = **ZRS** en la región principal **+** copia **GRS-style** a la región secundaria.

> **6 copias en total**: 3 en 3 zonas distintas de la región principal (ZRS) + 3 en la región hermana (LRS).

Resultado: protección contra fallo de zona **Y** contra fallo de región. Es la **opción de máxima resiliencia** que ofrece Azure Storage.

**Durabilidad: ≥ 16 nueves al año.**

### RA-GZRS

Igual que GZRS, pero con lectura activa en la región secundaria (mismo concepto que RA-GRS).

### Tabla resumen — esta es la que tenéis que retener

| Opción | Copias en primary | Copias en secondary | Lectura sec. | Durabilidad/año |
|---|---|---|---|---|
| LRS | 3 (mismo DC) | — | — | ≥ 11 nueves |
| ZRS | 3 (en 3 zonas) | — | — | ≥ 12 nueves |
| GRS | 3 (mismo DC) | 3 (LRS) | ❌ No | ≥ 16 nueves |
| RA-GRS | 3 (mismo DC) | 3 (LRS) | ✅ Sí | ≥ 16 nueves |
| GZRS | 3 (en 3 zonas) | 3 (LRS) | ❌ No | ≥ 16 nueves |
| RA-GZRS | 3 (en 3 zonas) | 3 (LRS) | ✅ Sí | ≥ 16 nueves |

### 📌 Reglas prácticas (sencillas)

| Tipo de carga | Replicación a usar |
|---|---|
| Dev/test, copias regenerables | **LRS** |
| Producción (mínimo) | **ZRS** |
| Producción + DR (Disaster Recovery) | **GZRS** |
| Producción + DR + lectura geográfica | **RA-GZRS** |

### ⚠️ Caveat MUY importante

**El tier Archive NO está disponible en ZRS, GZRS ni RA-GZRS.** Solo en LRS, GRS y RA-GRS.

¿Por qué importa? Si necesitáis archivar datos antiguos a precio bajísimo Y a la vez quereis zone redundancy, **no se puede directamente** — hay que diseñar una arquitectura con dos cuentas distintas.

📚 **Fuente**: https://learn.microsoft.com/en-us/azure/storage/common/storage-redundancy

---

## 0:21 — Tipos de Cuentas de Almacenamiento · 3 min · Slide 8

### Las 4 variantes que existen

Microsoft documenta **cuatro tipos recomendados** (todos los demás están retirados o en deprecación):

| Tipo | Soporta | Cuándo usarla |
|---|---|---|
| **Standard general-purpose v2 (GPv2)** | Blobs + Files + Queues + Tables | ✅ **El 95% de los casos.** Por defecto. |
| **Premium block blobs** | Solo Blobs | Latencia muy baja en blobs (IoT, logs en tiempo real) |
| **Premium file shares** | Solo Files | SMB/NFS de alto rendimiento (VDI, BBDD sobre carpeta) |
| **Premium page blobs** | Solo Page Blobs | Discos de VM ultra-rápidos |

### Analogía

- **Standard** = disco duro corriente: barato, suficiente para casi todo.
- **Premium** = SSD NVMe profesional: caro, pero altísima velocidad.

### 📌 Regla de oro

> Empezad **siempre** con **Standard GPv2**. Solo subid a Premium si tenéis una **necesidad medible** que lo justifique. Por ejemplo: *"He medido y mi aplicación necesita menos de 10 ms de latencia en este blob, y Standard me da 30 ms"*.

📚 **Fuente**: https://learn.microsoft.com/en-us/azure/storage/common/storage-account-overview#types-of-storage-accounts

---

## 0:24 — Tipos de Storage · 10 min · Slide 9

> Ya sabemos qué es la Storage Account. Ahora vemos **los cuatro servicios** que viven dentro.

---

### 🔹 Azure Blob Storage *(4 min)*

#### ¿Qué es?

**Blob = Binary Large Object**. Es **almacenamiento de objetos**: ficheros sueltos accesibles por una URL HTTPS pública (controlable por permisos). El servicio más usado de Azure Storage, con diferencia.

#### Analogía

Como **Google Drive o Dropbox**, pero a escala industrial y con tu app accediendo por código.

#### Tipos de blob (3 sabores)

| Tipo | Cómo funciona | Ejemplo de uso |
|---|---|---|
| **Block Blob** ✅ | Se sube en bloques en paralelo | Imágenes, vídeos, backups, documentos PDF |
| **Page Blob** | Bloques de 512 bytes, acceso aleatorio | Discos virtuales (VHD) de máquinas virtuales |
| **Append Blob** | Solo permite añadir al final, nunca modificar | **Logs de aplicaciones** — garantía de inmutabilidad |

> Para principiantes: **el 99% de las veces usaréis Block Blob**. Page Blob lo gestiona Azure por vosotros para los discos de las VMs. Append Blob es para casos de logging.

#### Access Tiers — la magia del ahorro de coste

Cada blob individualmente puede estar en uno de **4 niveles** según con qué frecuencia lo accedéis:

| Tier | Coste de almacenar | Coste de leer | Tiempo mínimo guardado | Tiempo de acceso |
|---|---|---|---|---|
| **Hot** | Más caro | Más barato | — | inmediato |
| **Cool** | Más barato | Más caro | **30 días** | inmediato |
| **Cold** | Aún más barato | Aún más caro | **90 días** | inmediato |
| **Archive** | Muy barato | Muy caro | **180 días** | **¡horas!** ⚠️ |

#### Analogía de los tiers

Imaginad vuestra ropa:

- **Hot** = el armario del dormitorio. Todo a mano, espacio caro.
- **Cool** = la maleta debajo de la cama. Cuesta sacarla pero cabe más.
- **Cold** = el armario de la buhardilla. Pocas veces subís, pero ahí está todo.
- **Archive** = el guardamuebles del polígono. **Tienes que llamar y esperar a que lo traigan**.

#### Ejemplo real

Una empresa de medios sube vídeos:
- Vídeos de los últimos 30 días → **Hot** (la gente los ve).
- Vídeos del último año → **Cool** (alguien los ve a veces).
- Vídeos de hace +3 años → **Archive** (casi nadie, pero por contrato hay que guardarlos).

### ⚠️ Cuidado con dos cosas

**1. Penalización por borrado anticipado.** Si movéis un blob a Cool y lo borráis a los 21 días, **pagáis los 9 días que faltan** (30 - 21). Lo mismo con Cold (90 días) y Archive (180 días).

**2. Archive es "offline".** Para leer un blob en Archive hay que **rehidratarlo** primero a Hot/Cool/Cold:
- Prioridad **Standard**: hasta **15 horas** de espera.
- Prioridad **High**: menos de **1 hora** (solo blobs <10 GB), pero más cara.

### 📌 Lifecycle Management Policies

> Azure puede mover blobs **automáticamente** entre tiers según su antigüedad. Sin código, sin scripts, sin que vosotros tengáis que acordaros. Lo veremos en directo en la demo.

❓ ¿Por qué Archive tiene horas de "rehidratación"?
*(Porque está en almacenamiento offline — discos apagados o cintas. Coste mínimo a cambio de no tenerlo siempre encendido. Es para evidencia legal, backups regulatorios, "datos por si acaso").*

📚 **Fuente**: https://learn.microsoft.com/en-us/azure/storage/blobs/access-tiers-overview

---

### 🔹 Azure Files *(2 min) — solo introducción aquí, profundizamos después*

**Carpetas compartidas en la nube.** Los detalles van en el bloque siguiente. Por ahora: igual que un servidor de ficheros tradicional, pero gestionado por Azure y accesible desde cualquier sitio.

---

### 🔹 Azure Queues *(2 min)*

#### ¿Qué es?

Una **cola de mensajes** muy simple. Un programa **escribe mensajes**, otro programa los **lee y procesa**.

#### Analogía

Como la **cola del supermercado**: la cajera (consumidor) atiende una persona (mensaje) cada vez. Si hay mucha gente, se forma cola y esperan; nadie se pierde mientras no se vaya el supermercado.

#### Caso de uso real

Web de e-commerce:
- Cuando un cliente paga, la web mete un mensaje *"procesar pedido #1234"* en la cola.
- Una **función separada** (Azure Function) lee mensajes y los procesa: cobrar, generar factura, mandar email, avisar al almacén.
- Si la función se cae, los mensajes esperan en la cola hasta que vuelva. **No se pierde ningún pedido**.

#### Límites oficiales

- **64 KiB por mensaje** (texto pequeño, no ficheros).
- **500 TiB de capacidad por cola** (sí, **TiB**).
- **2.000 mensajes/seg por cola**, **20.000 mensajes/seg por Storage Account** (Microsoft, asumiendo mensajes de 1 KiB).

### ⚠️ Cuándo NO usar Azure Queues — usar Service Bus

Azure tiene **dos colas**: Queue Storage (la simple) y **Service Bus** (la avanzada). Cambiad a Service Bus si necesitáis:

| Necesidad | Ejemplo |
|---|---|
| **Pub/Sub** (un mensaje, varios suscriptores) | Notificar a 5 servicios cuando hay un pedido |
| **Garantía estricta de orden FIFO** | Procesar transacciones en orden exacto |
| **Entrega exactly-once** | Asegurar que un cobro se hace exactamente 1 vez |
| **Mensajes >64 KiB** | Pasar payloads grandes (Service Bus Premium llega a 100 MB) |

> Para principiantes: si necesitáis algo más sofisticado que "productor → cola → consumidor", id directos a Service Bus.

📚 **Fuente**: https://learn.microsoft.com/en-us/azure/storage/queues/scalability-targets

---

### 🔹 Azure Tables *(2 min)*

#### ¿Qué es?

Una **base de datos NoSQL clave-valor** muy básica y muy barata. Cada fila tiene una `PartitionKey`, una `RowKey` y los atributos que queráis. Sin esquema fijo.

#### Analogía

Como una **hoja de cálculo de Google Sheets** pero distribuida y escalable. La diferencia: solo puedes buscar de forma rápida por las dos primeras columnas.

#### Limitaciones (importantes)

- **No tiene índices secundarios.** Si no buscas por `PartitionKey + RowKey`, va MUY lento.
- **No hay relaciones** entre tablas (sin JOINs).
- **No tiene queries complejas** (no hay GROUP BY, etc).

### ⚠️ Para apps nuevas

> En 2026, **Azure Tables es prácticamente legacy.** Cosmos DB tiene una **Table API** 100% compatible con muchas más prestaciones (índices secundarios, multi-región, SLA del 99,999%). Para proyectos nuevos pensad primero en **Cosmos DB Table API** (Clase 6).

---

## 0:34 — Azure Files (en profundidad) · 5 min · Slide 10

### ¿Qué es?

Carpetas compartidas en red, exactamente como las de un servidor Windows o un NAS, pero **alojadas en Azure**.

### Protocolos

- **SMB** (Server Message Block) — el clásico de Windows. También funciona en Linux con el paquete `cifs-utils`, y nativo en macOS.
- **NFS v4.1** — el clásico de Unix/Linux. Solo en cuentas **Premium File Shares** (`FileStorage` kind).

### Casos de uso clásicos

1. **Lift & shift de aplicaciones legacy.**
   > Tenéis una app antigua que escribe en `\\fileserver\compartida`. La movéis a Azure Files y **no tocáis ni una línea de código** — la ruta SMB se redirige a Azure.

2. **Carpetas compartidas entre máquinas virtuales** o entre contenedores.

3. **Perfiles de usuario en VDI** (Azure Virtual Desktop, Citrix). Cada usuario lleva su perfil al escritorio que use.

4. **Configuración compartida** entre instancias de la misma app (ej. ficheros .conf).

### Tiers de Files

| Tier | Velocidad | Coste | Cuándo usar |
|---|---|---|---|
| **Transaction Optimized** *(Standard)* | Media | Almacenamiento más caro, transacciones más baratas | Migraciones, muchas operaciones pequeñas |
| **Hot** *(Standard)* | Media | Equilibrado | Uso general activo |
| **Cool** *(Standard)* | Media | Almacenamiento más barato, transacciones más caras | Archivos poco accedidos |
| **Premium** *(`FileStorage`)* | Latencia <2 ms | Más caro, IOPS y throughput garantizados | Producción crítica, VDI, BBDD sobre share |

### Modelos de facturación *(novedad GA 2025)*

> En **enero 2025** Microsoft GA-lanzó **Provisioned v2**, que cambia las reglas del juego.

| Modelo | Almacenamiento | IOPS | Throughput | Cuándo usar |
|---|---|---|---|---|
| **Pay-as-you-go** | Por consumo real | Compartido | Variable | Dev/test, cargas impredecibles |
| **Provisioned v1** *(legacy)* | Reserva fija (mín 100 GiB) | Ligado a la capacidad | Ligado a la capacidad | Premium SSD |
| **Provisioned v2** *(GA 2025)* | **32 GiB – 256 TiB** | **500 – 50.000** (independiente) | **60 MiB/s – 5 GiB/s** (independiente) | ✅ Producción 2026+ |

### 📌 Lo importante de Provisioned v2

> **Desacopla las 3 dimensiones**: capacidad, IOPS y throughput. Antes, si querías más IOPS, tenías que pagar más capacidad aunque no la usaras. Ahora podéis tener un share de 100 GiB con 50.000 IOPS si lo necesitáis.

Además incluye un **IOPS burst bucket**: acumula créditos en momentos de baja carga y los gasta en picos (igual que las VMs serie B). Microsoft ha bajado el coste mínimo de un share de **$16/mes a $3,20/mes** con Provisioned v2.

📚 **Fuente**: https://techcommunity.microsoft.com/blog/azurestorageblog/azure-files-provisioned-v2-billing-model-for-flexibility-cost-savings-and-predic/4364093

---

## 0:39 — Azure Files Performance · 3 min · Slide 11

### ¿Cuándo necesitáis subir el rendimiento?

Hay dos caminos:

#### 1. Premium File Shares (`FileStorage` kind)

- SSD dedicado, latencia <2 ms.
- IOPS predecibles. Hasta **100.000 IOPS por share**.
- Fórmula simplificada (Provisioned v1):
  ```
  IOPS base       = 3.000 + 1 IOPS por cada GiB provisionado
  Throughput base = 200 MiB/s + 0,1 MiB/s por cada GiB
  ```
- Es decir: **a más capacidad, más rendimiento**. Para apps con cargas previsibles esto es suficiente.

#### 2. Migrar a Azure NetApp Files

Para cargas extremas. Lo vemos en el siguiente bloque.

📚 **Fuente**: https://learn.microsoft.com/en-us/azure/storage/files/storage-files-scale-targets

---

## 0:42 — Azure NetApp Files · 3 min · Slides 12-13

### ¿Qué es y por qué es distinto?

**Azure NetApp Files (ANF)** es un servicio **completamente distinto** de Azure Files. No es un Files "premium plus". Es otro producto, desarrollado en colaboración con NetApp, que corre sobre **hardware NetApp dedicado** dentro de los datacenters de Azure.

Soporta **NFS v3, NFS v4.1 y SMB**.

### ¿Para qué se usa?

Solo para cargas **extremadamente exigentes**:

- **SAP HANA** (base de datos en memoria de SAP).
- **Oracle Database** sobre NFS.
- **HPC** (supercomputación, simulación de ingeniería, genómica).
- Cualquier caso donde el rendimiento del almacenamiento **es lo que limita** a la aplicación.

### Service Levels (5 niveles)

| Nivel | Throughput | Latencia | Para qué |
|---|---|---|---|
| **Standard** | 16 MiB/s por TiB | sub-ms | Cargas generales de alto rendimiento |
| **Premium** | 64 MiB/s por TiB | sub-ms | Bases de datos, HPC |
| **Ultra** | 128 MiB/s por TiB | sub-ms | SAP HANA scale-up |
| **Flexible** | mín 128 MiB/s · máx 5 × 128 × TiB del pool | sub-ms | Throughput **independiente** de capacidad |
| **Elastic** *(preview)* | 32 MiB/s por TiB · zone-redundant | single-digit ms | Misión crítica multi-AZ |

### Ejemplo numérico (Flexible)

| Tamaño del pool | Throughput mínimo | Throughput máximo |
|---|---|---|
| 1 TiB | 128 MiB/s | 640 MiB/s |
| 10 TiB | 128 MiB/s | **6.400 MiB/s** |
| 100 TiB | 128 MiB/s | **64.000 MiB/s** |

Microsoft Learn lo describe textualmente: *"The maximum throughput is 5 × 128 MiB/s/TiB × pool size in TiB."*

### ⚠️ Cuidado con el coste

ANF es **significativamente más caro** que Files Premium. Tamaño mínimo de capacity pool:
- **1 TiB** con Standard networking (GA).
- **4 TiB** con Basic networking (legacy).

> **Regla pedagógica**: si en duda, empezad con **Files Premium**. ANF solo se justifica cuando habéis medido y el storage es claramente el cuello de botella.

📚 **Fuentes**:
- https://learn.microsoft.com/en-us/azure/azure-netapp-files/azure-netapp-files-service-levels
- https://learn.microsoft.com/en-us/azure/azure-netapp-files/azure-netapp-files-resource-limits

---

## 0:43 — Migraciones de datos · 1 min · Slide 14

### ¿Cómo movéis datos a Azure Storage?

Depende de **cuántos datos tenéis** y **cuánto ancho de banda**:

| Herramienta | Tipo | Volumen recomendado | Para qué |
|---|---|---|---|
| **AzCopy** | CLI (línea de comandos) | Cualquiera | Scripts, automatización, CI/CD |
| **Storage Explorer** | App de escritorio (GUI) | Pequeño/medio | Exploración visual, drag & drop |
| **Azure File Sync** | Agente Windows | Cualquiera | Híbrido on-prem ↔ cloud (caché local) |
| **Data Box Disk** | **Discos físicos** que llegan por mensajería | hasta 35 TB / pedido | Sin necesidad de subir por internet |
| **Data Box** | **Caja física** (~100×60×30 cm) | hasta 80 TB / pedido | Migración masiva |
| **Data Box Heavy** | **Pallet completo** (sí, en pallet) | hasta 800 TB / pedido | Migrar un datacenter entero |

### 📌 Regla práctica

- **<1 TB** → AzCopy o Storage Explorer.
- **1–40 TB** → Data Box Disk (Azure os manda discos cifrados a la oficina).
- **>40 TB** → Data Box / Data Box Heavy (un *appliance* que llega en pallet).

> Sí, **Microsoft os manda hardware físico en camión**. Si vuestro internet va a tardar 3 meses en subir 100 TB, es mucho más rápido y barato meter los datos en su caja, mandarlos por mensajería, y que Microsoft los suba localmente.

📚 **Fuente**: https://learn.microsoft.com/en-us/azure/databox/data-box-overview

---

## 0:44 — Resumen · 1 min · *(volver al Slide 9 para repasar)*

> Recapitulando los 6 puntos clave:
>
> 1. **Storage Account** = paraguas para los 4 servicios (Blob, Files, Queue, Table). Nombre único global, 3-24 minúsculas/dígitos.
> 2. **Replicación**: LRS (11 9s, 1 DC) → ZRS (12 9s, 3 zonas) → GRS / GZRS (16 9s, multi-región). **Producción mínima: ZRS.** Archive solo en LRS/GRS/RA-GRS.
> 3. **Blobs** = Block / Page / Append. **Tiers Hot / Cool / Cold / Archive** + **Lifecycle policies** para automatizar.
> 4. **Files** = SMB/NFS. Novedad GA 2025: **Provisioned v2** con IOPS y throughput independientes (32 GiB-256 TiB · 500-50.000 IOPS · 60 MiB/s-5 GiB/s).
> 5. **NetApp Files** = solo cuando el storage es el cuello de botella (SAP, Oracle, HPC). Mínimo 1 TiB capacity pool.
> 6. **Migraciones**: AzCopy <1 TB → Data Box >40 TB.

> ¿Alguna pregunta antes de pasar a la demo?

---

# DEMO (15 min)

---

## 🛠️ Antes de empezar — preparación

> **IMPORTANTE.** Para que la demo no consuma los 15 min en `terraform apply`, conviene tener la infra **ya desplegada antes de empezar la clase** (5 min antes, en cuanto entra el primer alumno).
>
> ```bash
> cd demo-storage
> terraform apply -auto-approve     # tarda ~3 minutos
> ```
>
> Cuando termina tienes:
>
> - 1 Resource Group `rg-demo-storage` en **Sweden Central** (3 AZ disponibles)
> - 1 Storage Account `stdemounir2026sc` (Standard GPv2, LRS, Hot, TLS 1.2, soft-delete 7d, versioning, change feed)
> - 1 Blob container `demo-blobs` (privado)
> - 1 Files share `demo-files` (SMB)
> - 1 Queue `demo-queue`
> - 1 Table `demoTable`
> - 1 VM Ubuntu 24.04 **ARM64** (**Standard_B2pts_v2** — ARM Ampere Altra, free tier eligible) que ya ha montado el Files share en `/mnt/azfiles`
> - 1 Lifecycle policy aplicada (Hot → Cool 30d → Archive 90d → Delete 365d)
>
> 💡 **Tip pedagógico para alumnos**: la VM usa **`Standard_B2pts_v2`** — procesador **ARM Ampere Altra** (no Intel/AMD), 2 vCPU, 1 GiB RAM, **burstable**. Está dentro del **Azure Free Tier 12 meses** (750 h/mes).
>
> Por qué ARM en lugar de x86_64:
> - **Misma o mejor relación rendimiento/precio** para cargas web, contenedores, dev/test.
> - **20-40% más eficiencia energética** → menor coste y menor huella de carbono.
> - Es la dirección de viaje del cloud: AWS Graviton, Azure Cobalt 100, Google Axion.
> - La imagen Ubuntu es exactamente la misma, solo cambia el SKU (`server-arm64`).
>
> Y **Sweden Central** se alimenta mayoritariamente con **energía renovable** (hidroeléctrica + eólica). Detalle relevante si os preguntan por sostenibilidad en cloud.
>
> El script `demo.sh` automatiza los 9 pasos siguientes. Puedes ejecutarlo entero (con `Enter` entre paso y paso), o ir comando a comando como guion.

---

## 0:45 — Paso 1 · Vamos a ver lo que hemos creado · 2 min

> *Compartir terminal y portal en pantalla.*
>
> Antes de empezar, fijaos: con **un solo `terraform apply`** he creado **15 recursos** en Azure. Mirad lo que tenemos:

```bash
# Ver los outputs definidos en outputs.tf
# (nombres, IPs, claves, URL del portal...)
terraform output

# Listar TODOS los recursos del Resource Group
# El --output table convierte JSON en tabla legible
az resource list \
  --resource-group rg-demo-storage \
  --output table
```

> **Ahora abrimos el portal** *(pegar la URL del output `portal_url`)*. Esta es la Storage Account.
>
> Fijaos en el menú lateral del portal — hay **4 secciones** que corresponden a los 4 servicios que vimos en teoría:
>
> - **Containers** → los Blobs
> - **File shares** → los Files
> - **Queues** → las colas
> - **Tables** → las tablas NoSQL
>
> En **Configuration** veis: `Standard`, `LRS`, `StorageV2`, `Hot`, `TLS 1.2` — exactamente lo que pusimos en Terraform. En **Data protection** veis el soft-delete a 7 días y el versioning que también configuramos.

---

## 0:47 — Paso 2 · Blob Storage en acción · 5 min

> Vamos a guardar variables que necesitamos varias veces:

```bash
# Capturamos la clave secreta de la Storage Account en una variable
# (-raw saca el valor sin comillas; sensitive en outputs.tf no impide leerlo)
ACCOUNT_KEY=$(terraform output -raw storage_account_key)

# Nombre corto de la Storage Account, para no escribirlo cada vez
SA="stdemounir2026sc"
```

### 2.1 — Subir un fichero (blob) al container

```bash
# Crear un fichero de prueba en /tmp con la fecha actual
echo "Hola desde Azure Blob Storage. $(date)" > /tmp/demo.txt

# Subirlo al container "demo-blobs"
#   --overwrite : si ya existe, lo sobrescribe (sin pedir confirmación)
az storage blob upload \
  --account-name $SA --account-key $ACCOUNT_KEY \
  --container-name demo-blobs \
  --name demo.txt \
  --file /tmp/demo.txt \
  --overwrite
```

> **Qué deberías ver**: un JSON con `etag`, `lastModified` y demás metadatos del blob recién subido.

### 2.2 — Listar lo que hay en el container

```bash
az storage blob list \
  --account-name $SA --account-key $ACCOUNT_KEY \
  --container-name demo-blobs \
  --query "[].{Name:name, Tier:properties.blobTier, Size:properties.contentLength}" \
  --output table
```

> **Qué deberías ver**: una tabla con tu blob `demo.txt` en tier **`Hot`** (porque la cuenta está en Hot por defecto).
>
> El parámetro `--query` usa **JMESPath**: filtra el JSON de Azure y extrae solo los campos que pedimos.

### 2.3 — Cambiar el blob de tier: Hot → Cool

> Imaginad que este blob es un vídeo de hace 2 meses. Ya casi nadie lo ve. Lo movemos a Cool para ahorrar coste de almacenamiento.

```bash
# Cambiar el tier del blob
az storage blob set-tier \
  --account-name $SA --account-key $ACCOUNT_KEY \
  --container-name demo-blobs \
  --name demo.txt \
  --tier Cool

# Verificar el cambio
az storage blob show \
  --account-name $SA --account-key $ACCOUNT_KEY \
  --container-name demo-blobs --name demo.txt \
  --query "{Name:name, Tier:properties.blobTier}" \
  --output table
```

> **Qué deberías ver**: ahora `Tier=Cool`. **Pasamos al portal**, refrescamos la vista de blobs y vemos el cambio reflejado.

### ⚠️ Cuidado en clase

> El blob ya está sujeto a la **penalización de 30 días de retención mínima en Cool**. Si lo borráramos ahora, pagaríamos los 30 días completos en Cool.

### 2.4 — SAS URL: compartir un fichero sin compartir credenciales

> **SAS = Shared Access Signature** = una URL temporal con permisos limitados. Es como **una llave de hotel**: solo abre tu habitación, solo durante tu estancia.

```bash
# Calcular fecha de expiración: ahora + 1 hora, en formato ISO 8601 UTC
# Tenemos dos sintaxis (macOS y GNU/Linux) por compatibilidad:
EXPIRY=$(date -u -v+1H '+%Y-%m-%dT%H:%MZ' 2>/dev/null \
         || date -u -d '+1 hour' '+%Y-%m-%dT%H:%MZ')

# Generar la SAS URL: solo lectura ("r"), válida 1 hora
az storage blob generate-sas \
  --account-name $SA --account-key $ACCOUNT_KEY \
  --container-name demo-blobs --name demo.txt \
  --permissions r \
  --expiry $EXPIRY \
  --full-uri \
  --output tsv
```

> **Qué deberías ver**: una URL larga que termina en `?sig=...&se=...&sp=r`.
>
> Para probarla, abrir otra terminal y hacer:
>
> ```bash
> # Descargar SIN credenciales — solo con la URL temporal
> curl <URL_QUE_ACABA_DE_SALIR>
> ```
>
> Y veréis el contenido del fichero en pantalla.

### 📌 Caso de uso real

> Un cliente externo necesita descargar un documento. **No le dais ni la cuenta de Azure ni la Storage Account key.** Le mandáis una SAS URL que **caduca en 1 hora**. Después de la hora, la URL deja de funcionar — sin necesidad de revocar nada.

---

## 0:52 — Paso 3 · Azure Files montado en una VM · 3 min

> Esto es probablemente lo más visual de la demo. Cuando creamos la VM, le metimos un script `cloud-init` que **se ejecuta al primer arranque** y que:
> 1. Instala el cliente SMB (`cifs-utils`).
> 2. **Monta el Azure Files share en `/mnt/azfiles`**.
> 3. Lo añade a `/etc/fstab` (para que persista entre reinicios).
> 4. Crea un fichero `desde-la-vm.txt` para que veamos que funciona.

```bash
# Conectar a la VM por SSH (la IP la tenemos en el output)
ssh azureuser@$(terraform output -raw vm_public_ip)
```

> **Una vez dentro de la VM**, ejecutamos:

```bash
# Listar /mnt/azfiles — vemos los ficheros que cloud-init creó
ls -la /mnt/azfiles/

# Leer el fichero que cloud-init dejó en el share
cat /mnt/azfiles/desde-la-vm.txt

# Ver el mount como un disco más (con df)
# Debería aparecer algo tipo:
#   //stdemounir2026sc.file.core.windows.net/demo-files  1.0G  ...  /mnt/azfiles
df -h | grep azfiles

# Escribir un nuevo fichero desde la VM
echo "Hola desde la VM $(date)" >> /mnt/azfiles/eventos.log

# Volver a la máquina del profesor
exit
```

> **Volver al portal** → Storage Account → File shares → demo-files → veréis los ficheros aparecer **en tiempo real**.
>
> **Lo importante**: el share es **bidireccional**. Lo que escribís desde la VM aparece inmediatamente en el portal, en la CLI, y en otra VM que estuviera montando el mismo share. **Es una sola carpeta compartida**, no copias.

### 📌 Caso de uso real

> Una app legacy escribe en `\\fileserver\compartida` para guardar facturas en PDF. **La movéis a Azure Files** y solo cambiáis la ruta SMB. **No tocáis ni una línea de código** y de paso ganáis 11 nueves de durabilidad y backup automático.

---

## 0:55 — Paso 4 · Azure Queue · 2 min

> Vamos a simular el patrón **productor → cola → consumidor**.

```bash
# Encolar 3 mensajes simulando "pedidos" entrando
# Bucle for de 1 a 3
for i in 1 2 3; do
  az storage message put \
    --account-name $SA --account-key $ACCOUNT_KEY \
    --queue-name demo-queue \
    --content "Pedido #$i"
done
```

> **Qué deberías ver**: 3 respuestas JSON con `messageId`, `insertionTime` y `expirationTime` (por defecto los mensajes caducan en 7 días si nadie los procesa).

```bash
# Ver cuántos mensajes hay en la cola
az storage queue stats \
  --account-name $SA --account-key $ACCOUNT_KEY \
  --name demo-queue \
  --output table
```

> Debería aparecer algo como `ApproximateMessagesCount=3`. *"Approximate"* porque Azure no recuenta uno a uno cada vez — es eventualmente consistente.

```bash
# Peek = leer SIN desencolar (el mensaje sigue ahí esperando consumidor)
# (a diferencia de "get", que sí lo retira de la cola)
az storage message peek \
  --account-name $SA --account-key $ACCOUNT_KEY \
  --queue-name demo-queue \
  --output table
```

### 📌 Idea clave

> Si nuestro **consumidor** (función Azure, microservicio…) se cae, los mensajes esperan en la cola hasta que vuelva. **No se pierde ningún pedido.**
>
> Capacidad oficial: hasta **500 TiB por cola**, **2.000 mensajes/seg por cola**, **20.000 mensajes/seg por Storage Account**.

---

## 0:57 — Paso 5 · Azure Table · 1 min

```bash
# Insertar 2 entidades en la tabla demoTable
# PartitionKey + RowKey forman la clave única
az storage entity insert \
  --account-name $SA --account-key $ACCOUNT_KEY \
  --table-name demoTable \
  --entity PartitionKey=ES RowKey=001 Nombre=Roberto Ciudad=Madrid

az storage entity insert \
  --account-name $SA --account-key $ACCOUNT_KEY \
  --table-name demoTable \
  --entity PartitionKey=ES RowKey=002 Nombre=Lucía Ciudad=Barcelona

# Consultar todas las entidades cuya PartitionKey sea "ES"
# La sintaxis "PartitionKey eq 'ES'" es OData (estándar de queries REST)
az storage entity query \
  --account-name $SA --account-key $ACCOUNT_KEY \
  --table-name demoTable \
  --filter "PartitionKey eq 'ES'" \
  --output table
```

> **Qué deberías ver**: dos filas con Roberto y Lucía.

### ⚠️ Recordatorio

> NoSQL clave-valor, sin esquema. Para apps nuevas pensad antes en **Cosmos DB Table API** (Clase 6).

---

## 0:58 — Paso 6 · Lifecycle Policy en el portal · 2 min

> **Volvemos al portal**: Storage Account → **Data management → Lifecycle management**.
>
> Veréis la regla `demo-blobs-tiering` que creó Terraform:
>
> ```
> SI el blob está en demo-blobs/
>   Y no se ha modificado en >30 días  →  mover a Cool
>   Y no se ha modificado en >90 días  →  mover a Archive
>   Y no se ha modificado en >365 días →  borrar
> ```

### 📌 Idea clave

> **Cero código, cero scripts, cero responsabilidad operativa**. Azure ejecuta la regla automáticamente todos los días. Si tenéis un volumen grande de blobs con patrón de acceso decreciente — caso típico: logs, backups, datos históricos — esta regla sola **os puede ahorrar muchísimo coste** sin escribir una sola línea.

---

## 1:00 — Paso 7 · Limpieza · 1 min

> Lo último, y nunca lo olvidéis: **siempre destruimos lo que ya no usamos**, sobre todo en demos. Con un solo comando se borra todo:

```bash
terraform destroy -auto-approve
```

> **Coste estimado de esta hora de demo:**
> - **Con free tier activo** (cuenta nueva, 12 meses): ~0,005 €
> - **Sin free tier**: ~0,02 €
>
> Pero si dejáis la VM corriendo todo el mes, son ~5-10 €. Por eso siempre `destroy` al final.

---

## Cierre · *(opcional si sobra tiempo)*

> Hoy hemos cubierto:
>
> - **Storage Account** y los 4 servicios que viven dentro.
> - **6 modelos de replicación** y cuándo elegir cada uno.
> - **Tiers de Blob** (Hot/Cool/Cold/Archive) y automatización con Lifecycle policies.
> - **Azure Files** con su novedad GA 2025 (Provisioned v2).
> - **NetApp Files** y cuándo justifica su coste.
> - **Migraciones** (incluido el "Microsoft te manda hardware en pallet").
>
> En la **Clase 5** seguimos con **Azure Compute** — VMs, Availability Sets, Scale Sets — y entráis en AKS.
>
> Como siempre, el material y el código de la demo están en el repositorio del curso.

---

## 📚 Referencias oficiales (todas verificadas en mayo 2026)

- **Storage redundancy** (LRS/ZRS/GRS/GZRS, durabilidad 11-16 nueves):
  https://learn.microsoft.com/en-us/azure/storage/common/storage-redundancy
- **Storage Account types** (GPv2, Premium variants):
  https://learn.microsoft.com/en-us/azure/storage/common/storage-account-overview
- **Blob access tiers** (Hot/Cool/Cold/Archive, retención mínima, rehydration):
  https://learn.microsoft.com/en-us/azure/storage/blobs/access-tiers-overview
- **Blob lifecycle management**:
  https://learn.microsoft.com/en-us/azure/storage/blobs/lifecycle-management-overview
- **Azure Files Provisioned v2** (32 GiB-256 TiB, 500-50.000 IOPS):
  https://learn.microsoft.com/en-us/azure/storage/files/understanding-billing
- **Azure Files scale targets**:
  https://learn.microsoft.com/en-us/azure/storage/files/storage-files-scale-targets
- **Queue scale targets** (64 KiB / 500 TiB / 2.000-20.000 msg/s):
  https://learn.microsoft.com/en-us/azure/storage/queues/scalability-targets
- **Azure NetApp Files service levels** (Standard/Premium/Ultra/Flexible/Elastic):
  https://learn.microsoft.com/en-us/azure/azure-netapp-files/azure-netapp-files-service-levels
- **Azure NetApp Files resource limits** (capacity pool 1 TiB GA / 4 TiB legacy):
  https://learn.microsoft.com/en-us/azure/azure-netapp-files/azure-netapp-files-resource-limits
- **Azure Free Services** (B2ats v2 / B2pts v2 free tier 750 h/mes 12 meses):
  https://azure.microsoft.com/en-us/pricing/free-services/
- **Provider Terraform `hashicorp/azurerm`**:
  https://github.com/hashicorp/terraform-provider-azurerm/tree/main/website/docs/r

---

*Material verificado contra Microsoft Learn y GitHub `hashicorp/terraform-provider-azurerm` — mayo 2026*
*Roberto Arocha García · UNIR — Módulo 3 Azure*
