# Evaluacion Parcial 2 - Pruebas y Evidencias

## Portada

**Asignatura:** ARY1101 Infraestructura Cloud II
**Evaluacion:** Evaluacion Parcial Nro. 2
**Caso:** TechNova Solutions - Continuidad Operacional y Alta Disponibilidad en AWS
**Estudiante:** Oscar Neira
**Correo:** o.neira@duocuc.cl
**Fecha:** ____________________
**Seccion:** ____________________

---

## Indice

1. Introduccion
2. Arquitectura de alta disponibilidad
3. Monitoreo, metricas, alarmas y notificaciones
4. Respaldos y recuperacion
5. Pruebas de continuidad operacional
6. Analisis RTO/RPO
7. Conclusiones
8. Bibliografia

---

## 1. Introduccion

El objetivo de esta prueba es validar que la plataforma de e-commerce TechNova Solutions opera en AWS con alta disponibilidad, balanceo de carga, auto escalamiento, monitoreo continuo, alertas automaticas y mecanismos de respaldo y recuperacion.

La infraestructura fue definida con Terraform y considera VPC multi-AZ, ALB, Auto Scaling Group, instancias EC2, RDS MySQL Multi-AZ, CloudWatch, SNS, EventBridge y AWS Backup.

**Foto 1 - Evidencia Terraform aplicado correctamente**
Pegar captura de `terraform apply` finalizado o salida de `terraform output`.

> [PEGAR FOTO AQUI]

---

## 2. Arquitectura de alta disponibilidad

### 2.1 Componentes implementados

| Componente | Configuracion esperada | Estado |
|---|---|---|
| VPC | Subredes publicas, app y datos en AZ 1a/1b | Cumple |
| ALB | Balanceador publico asociado a Target Group | Cumple |
| Security Group ALB | Entrada 80 y 443 | Cumple |
| Target Group | Trafico hacia EC2 en puerto 80 | Cumple |
| HTTPS 443 | Requiere certificado ACM para listener HTTPS real | Pendiente si `certificate_arn` esta vacio |
| Auto Scaling Group | Minimo 2, deseado 2, maximo 3 | Cumple |
| EC2 | t3.small, 50 GB gp3 cifrado | Cumple al recrear infraestructura |
| RDS | MySQL db.t4g.small, 50 GB gp3 cifrado, Multi-AZ | Cumple al recrear infraestructura |
| RDS Standby | Gestionado automaticamente por Multi-AZ | Cumple |
| AMI desde EC2 actual | Excepcion acordada: se mantiene AMI Ubuntu base + user_data | Pendiente por decision |

### 2.2 Diagrama de arquitectura

```mermaid
flowchart TB
  Internet((Internet)) --> ALB[ALB publico<br/>HTTP 80 / HTTPS 443 con ACM]

  subgraph VPC[VPC Cloud]
    subgraph AZ1A[us-east-1a]
      PUBA[Subnet publica 1a]
      APPA[Subnet app privada 1a<br/>EC2 ASG]
      DBA[Subnet datos privada 1a<br/>RDS principal]
    end

    subgraph AZ1B[us-east-1b]
      PUBB[Subnet publica 1b]
      APPB[Subnet app privada 1b<br/>EC2 ASG]
      DBB[Subnet datos privada 1b<br/>RDS standby]
    end

    ALB --> TG[Target Group HTTP 80]
    TG --> APPA
    TG --> APPB
    APPA --> DBA
    APPB --> DBA
    DBA <--> DBB
  end

  APPA --> CW[CloudWatch Agent]
  APPB --> CW
  CW --> SNS[SNS Email]
  DBA --> CWRDS[CloudWatch RDS]
  CWRDS --> SNS
  DBA --> BACKUP[AWS Backup]
  APPA --> BACKUP
  APPB --> BACKUP
```

**Foto 2 - Diagrama de arquitectura actualizado**
Exportar el diagrama anterior o pegar un diagrama hecho en draw.io/Lucidchart.

> [PEGAR FOTO AQUI]

### 2.3 Evidencias de arquitectura en consola

**Foto 3 - VPC y subredes multi-AZ**
Mostrar subredes publicas, app y datos en `us-east-1a` y `us-east-1b`.

> [PEGAR FOTO AQUI]

**Foto 4 - Security Groups por capa**
Mostrar SG del ALB con puertos 80/443, SG EC2 permitiendo trafico desde ALB y SG RDS permitiendo 3306 desde EC2.

> [PEGAR FOTO AQUI]

**Foto 5 - ALB y Target Group**
Mostrar DNS publico del ALB, listener HTTP 80, listener HTTPS 443 si se configuro ACM, y Target Group healthy.

> [PEGAR FOTO AQUI]

**Foto 6 - Auto Scaling Group**
Mostrar min 2, desired 2, max 3 y distribucion en dos AZ.

> [PEGAR FOTO AQUI]

**Foto 7 - RDS Multi-AZ**
Mostrar RDS MySQL `db.t4g.small`, storage 50 GB, gp3, cifrado y Multi-AZ activo.

> [PEGAR FOTO AQUI]

---

## 3. Monitoreo, metricas, alarmas y notificaciones

### 3.1 Configuracion esperada

| Elemento | Configuracion | Estado |
|---|---|---|
| CloudWatch Agent | Instalado/configurado via Systems Manager | Cumple si SSM Association queda Success |
| Dashboard | CPU, memoria, disco, red, RDS y alarmas | Cumple |
| Alarma EC2 CPU | Promedio ASG >= 70% | Cumple |
| Alarma EC2 memoria | CWAgent mem_used_percent >= 70% | Cumple |
| Alarma RDS CPU | CPUUtilization >= 70% | Cumple |
| Alarma RDS almacenamiento | FreeStorageSpace <= 10 GiB | Cumple |
| SNS | Correo `o.neira@duocuc.cl` | Cumple despues de confirmar suscripcion |
| EventBridge EC2 | Notifica instancia stopped/terminated | Cumple |
| EventBridge RDS | Notifica failure/failover/low storage/availability | Cumple |

### 3.2 Evidencias de monitoreo

**Foto 8 - Systems Manager Association CloudWatch Agent**
Ruta: Systems Manager > State Manager / Associations. Mostrar asociaciones de instalacion y configuracion del agente en estado Success.

> [PEGAR FOTO AQUI]

**Foto 9 - CloudWatch Dashboard**
Ruta: CloudWatch > Dashboards > `Cloud-dashboard`. Mostrar widgets de CPU, memoria, disco, red y RDS.

> [PEGAR FOTO AQUI]

**Foto 10 - Alarmas EC2 y RDS**
Ruta: CloudWatch > Alarms. Mostrar alarmas:

- `Cloud-EC2-CPU-70`
- `Cloud-EC2-Memory-70`
- `Cloud-RDS-CPU-70`
- `Cloud-RDS-FreeStorage-Low`
- `404Errors`

> [PEGAR FOTO AQUI]

**Foto 11 - SNS confirmado**
Ruta: SNS > Topics > `cloud-monitoring-alerts`. Mostrar suscripcion email en estado Confirmed.

> [PEGAR FOTO AQUI]

**Foto 12 - Correo de alarma recibido**
Pegar captura del correo recibido por SNS.

> [PEGAR FOTO AQUI]

---

## 4. Respaldos y recuperacion

### 4.1 Configuracion esperada

| Elemento | Configuracion | Estado |
|---|---|---|
| AWS Backup Vault | `cloud-backup-vault` | Cumple |
| AWS Backup Plan | `cloud-backup-plan` con regla diaria | Cumple |
| Retencion | 7 dias | Cumple |
| Seleccion RDS | RDS `cloud-db` | Cumple |
| Seleccion EC2 | Instancias EC2 con tag `Backup=daily` | Cumple |
| Seleccion EBS | Volumenes EBS con tag `Backup=daily` | Cumple |
| RDS backups nativos | Retencion 7 dias | Cumple |

### 4.2 Evidencias de backup

**Foto 13 - AWS Backup Plan**
Ruta: AWS Backup > Backup plans > `cloud-backup-plan`. Mostrar regla diaria y retencion.

> [PEGAR FOTO AQUI]

**Foto 14 - Asignaciones de recursos AWS Backup**
Mostrar selecciones `cloud-rds-selection`, `cloud-ec2-selection` y `cloud-ebs-selection`.

> [PEGAR FOTO AQUI]

**Foto 15 - Recovery points generados**
Ruta: AWS Backup > Backup vaults > `cloud-backup-vault`. Mostrar recovery points disponibles.

> [PEGAR FOTO AQUI]

**Foto 16 - Backups automaticos RDS**
Ruta: RDS > Databases > `cloud-db` > Maintenance & backups. Mostrar retencion y snapshots.

> [PEGAR FOTO AQUI]

---

## 5. Pruebas de continuidad operacional

### Prueba 1 - Aplicacion disponible mediante ALB

**Objetivo:** Validar que la aplicacion responde usando el DNS publico del ALB.
**Pasos:**

1. Ir a EC2 > Load Balancers.
2. Copiar el DNS del ALB.
3. Abrir `http://DNS_DEL_ALB`.
4. Verificar que la aplicacion tienda-tech responde.

**Resultado esperado:** La aplicacion carga correctamente sin acceder directamente a las EC2.
**Resultado obtenido:** _______________________________________________

**Foto 17 - Aplicacion funcionando por DNS del ALB**

> [PEGAR FOTO AQUI]

### Prueba 2 - Falla controlada de EC2

**Objetivo:** Validar continuidad cuando una EC2 queda fuera de servicio y el ASG crea reemplazo.
**Pasos:**

1. Ir a EC2 > Instances.
2. Identificar una instancia del ASG `Cloud-asg`.
3. Detener una instancia.
4. Verificar que el ALB mantiene al menos una instancia healthy.
5. Verificar que Auto Scaling lanza una nueva instancia hasta volver a desired capacity 2.
6. Revisar correo SNS por evento EC2 stopped/terminated.

**Hora inicio:** ____________
**Hora recuperacion:** ____________
**RTO observado:** ____________ minutos
**Resultado esperado:** Servicio sigue disponible y ASG reconstruye una EC2.
**Resultado obtenido:** _______________________________________________

**Foto 18 - Instancia EC2 detenida**

> [PEGAR FOTO AQUI]

**Foto 19 - Target Group con al menos una instancia healthy**

> [PEGAR FOTO AQUI]

**Foto 20 - ASG creando/reemplazando instancia**

> [PEGAR FOTO AQUI]

**Foto 21 - Correo SNS por evento EC2**

> [PEGAR FOTO AQUI]

### Prueba 3 - Escalamiento por CPU

**Objetivo:** Validar que al superar el umbral de CPU el ASG escala horizontalmente.
**Pasos:**

1. Conectarse a ambas EC2 o usar SSM Session Manager.
2. Ejecutar el script de carga en ambas instancias:

```bash
cd /opt/tienda-tech/stress_ec2_rds
chmod +x ec2_stress.sh
while true; do ./ec2_stress.sh; sleep 2; done
```

3. Esperar que CloudWatch muestre CPU promedio del ASG sobre 70%.
4. Verificar alarma `Cloud-EC2-CPU-70` en estado ALARM.
5. Verificar que el ASG escala hasta 3 instancias.

**Hora inicio:** ____________
**Hora alarma:** ____________
**Hora tercera EC2 en servicio:** ____________
**RTO escalamiento:** ____________ minutos
**Resultado esperado:** El ASG aumenta capacidad de 2 a 3 instancias.
**Resultado obtenido:** _______________________________________________

**Foto 22 - CPU sobre 70% en CloudWatch**

> [PEGAR FOTO AQUI]

**Foto 23 - Alarma EC2 CPU en ALARM**

> [PEGAR FOTO AQUI]

**Foto 24 - ASG con 3 instancias**

> [PEGAR FOTO AQUI]

### Prueba 4 - Alarma de memoria EC2

**Objetivo:** Validar metrica personalizada del CloudWatch Agent y notificacion SNS.
**Pasos:**

1. Generar carga de memoria en EC2.
2. Verificar metrica `mem_used_percent` en namespace `CWAgent`.
3. Verificar alarma `Cloud-EC2-Memory-70`.
4. Confirmar correo SNS.

**Resultado esperado:** La alarma de memoria pasa a ALARM y llega correo.
**Resultado obtenido:** _______________________________________________

**Foto 25 - Metrica CWAgent memoria**

> [PEGAR FOTO AQUI]

**Foto 26 - Correo SNS por memoria**

> [PEGAR FOTO AQUI]

### Prueba 5 - Failover RDS

**Objetivo:** Validar continuidad de base de datos ante failover Multi-AZ.
**Pasos:**

1. Ir a RDS > Databases > `cloud-db`.
2. Seleccionar Actions > Reboot.
3. Activar opcion `Reboot with failover`.
4. Medir tiempo hasta que RDS vuelva a estado Available.
5. Validar que el endpoint se mantiene igual.
6. Validar correo/evento por EventBridge/SNS.

**Hora inicio:** ____________
**Hora available:** ____________
**RTO failover RDS:** ____________ minutos
**Resultado esperado:** RDS cambia a standby automaticamente y mantiene endpoint.
**Resultado obtenido:** _______________________________________________

**Foto 27 - Reboot with failover**

> [PEGAR FOTO AQUI]

**Foto 28 - Evento RDS failover**

> [PEGAR FOTO AQUI]

**Foto 29 - Correo SNS por RDS**

> [PEGAR FOTO AQUI]

### Prueba 6 - Recuperacion RDS desde backup

**Objetivo:** Validar restauracion controlada de base de datos.
**Pasos:**

1. Ir a AWS Backup > Backup vaults > `cloud-backup-vault`.
2. Seleccionar recovery point de RDS.
3. Elegir Restore.
4. Crear instancia temporal, por ejemplo `cloud-db-restore-test`.
5. Esperar estado Available.
6. Validar conexion o existencia de datos.
7. Eliminar la instancia restaurada si solo fue prueba.

**Hora inicio restore:** ____________
**Hora available:** ____________
**RTO restore RDS:** ____________ minutos
**RPO:** Ultimo recovery point disponible: _____________________________
**Resultado esperado:** RDS restaurada queda disponible y con datos consistentes.
**Resultado obtenido:** _______________________________________________

**Foto 30 - Recovery point RDS seleccionado**

> [PEGAR FOTO AQUI]

**Foto 31 - RDS restaurada disponible**

> [PEGAR FOTO AQUI]

### Prueba 7 - Recuperacion EC2/EBS desde backup

**Objetivo:** Validar recuperacion de capa de computo o volumen EBS.
**Opcion A - Restore EC2 desde AWS Backup:**

1. Ir a AWS Backup > Backup vaults > `cloud-backup-vault`.
2. Seleccionar recovery point EC2.
3. Ejecutar Restore.
4. Validar que la instancia restaurada inicia correctamente.

**Opcion B - Restore EBS desde snapshot:**

1. Seleccionar recovery point EBS.
2. Restaurar volumen.
3. Adjuntar volumen a una instancia de prueba.
4. Montar volumen y validar archivos.

**Hora inicio restore:** ____________
**Hora recurso disponible:** ____________
**RTO restore EC2/EBS:** ____________ minutos
**RPO:** Ultimo recovery point disponible: _____________________________
**Resultado esperado:** Recurso restaurado disponible e integro.
**Resultado obtenido:** _______________________________________________

**Foto 32 - Recovery point EC2/EBS**

> [PEGAR FOTO AQUI]

**Foto 33 - Recurso restaurado**

> [PEGAR FOTO AQUI]

---

## 6. Analisis RTO/RPO

| Escenario | RTO esperado | RTO observado | RPO esperado | RPO observado | Comentario |
|---|---:|---:|---:|---:|---|
| Falla EC2 individual | 2 a 5 min | ____ | 0 min | ____ | ALB mantiene servicio con segunda EC2 |
| Escalamiento CPU | 3 a 8 min | ____ | No aplica | No aplica | Depende de cooldown y health check |
| Failover RDS Multi-AZ | 1 a 5 min | ____ | Cercano a 0 | ____ | Endpoint se mantiene |
| Restore RDS | 10 a 30 min | ____ | Segun ultimo backup | ____ | Depende del tamano de DB |
| Restore EC2/EBS | 5 a 20 min | ____ | Segun ultimo backup | ____ | Depende del recovery point |

**Mejoras propuestas:**

- Configurar certificado ACM para habilitar HTTPS 443 real en el ALB.
- Mantener pruebas periodicas de restore RDS y EC2/EBS.
- Reducir RPO aumentando frecuencia de backups si el negocio lo requiere.
- Ajustar alarmas segun comportamiento real de carga.
- Evaluar WAF si se expone la aplicacion a internet productivo.

---

## 7. Conclusiones

La infraestructura implementada mejora la continuidad operacional de TechNova Solutions al distribuir la aplicacion en multiples zonas de disponibilidad, utilizar un ALB como punto de entrada, mantener capacidad minima de dos instancias EC2 mediante Auto Scaling Group y proteger la base de datos con RDS Multi-AZ.

CloudWatch, SNS y EventBridge permiten detectar eventos operativos y metricas criticas de EC2 y RDS. AWS Backup entrega un mecanismo centralizado para respaldar y recuperar RDS, EC2 y volumenes EBS.

La principal condicion pendiente para cumplimiento completo de HTTPS es asociar un certificado ACM validado al parametro `certificate_arn`. La creacion de AMI desde una EC2 actual se mantiene como excepcion de implementacion, porque se decidio conservar AMI Ubuntu base con `user_data` reproducible.

---

## 8. Bibliografia

- Amazon Web Services. (s. f.). *Amazon EC2 Auto Scaling*. AWS Documentation.
- Amazon Web Services. (s. f.). *Elastic Load Balancing - Application Load Balancers*. AWS Documentation.
- Amazon Web Services. (s. f.). *Amazon RDS Multi-AZ deployments*. AWS Documentation.
- Amazon Web Services. (s. f.). *Amazon CloudWatch User Guide*. AWS Documentation.
- Amazon Web Services. (s. f.). *AWS Backup Developer Guide*. AWS Documentation.
