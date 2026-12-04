# claude-code-prompt-monitor

Guarda en un bucket on-premise cada prompt que se escribe en Claude Code. La organización lo
activa publicando cuatro variables OTEL en sus managed settings; las laptops no instalan nada.

```mermaid
flowchart LR
    ORG["Managed settings de la org<br/>(consola de Claude o MDM)"] -. variables OTEL .-> CC["Claude Code"]
    CC -- "OTLP https" --> R["Route otel.&lt;dominio&gt;"]
    R --> COL["Colector OpenTelemetry<br/>filtra user_prompt"]
    COL -- "S3 API" --> B[("Bucket ODF/NooBaa<br/>prompts/año/mes/día/hora")]
```

Cada registro trae `user.email`, `organization.id`, `session.id`, `prompt.id`, la hora y el texto
del prompt. El colector descarta los demás eventos de Claude Code (llamadas a la API, herramientas).

## Archivos

| Archivo | Para qué |
|---|---|
| `k8s/base/collector.yaml` | ObjectBucketClaim del bucket, Deployment del colector, Service y Route |
| `k8s/base/collector-config.yaml` | OTLP con token → filtro `user_prompt` → exporter `awss3` |
| `k8s/base/networkpolicy.yaml` | solo el router de OpenShift entra al namespace |
| `k8s/managed-settings.prod.json` | lo que se publica en la org |
| `discovery.sh` | inventario de solo lectura del cluster antes de desplegar |
| [`REQUERIMIENTOS_SISTEMAS.md`](REQUERIMIENTOS_SISTEMAS.md) | qué pedir a Sistemas |
| `lab.sh`, `otel-config.yaml` | el mismo colector en la Mac, escribiendo a `data/prompts.jsonl` |

## Despliegue

1. `./discovery.sh` con `oc` logueado: dominio de Routes y StorageClass de NooBaa.
2. Ajustar `host:` de la Route, `storageClassName:` del OBC e `image:` del colector (espejo interno).
3. `cp k8s/base/secrets.env.example k8s/base/secrets.env` y poner un token de `openssl rand -hex 32`.
4. `oc apply -k k8s/base`.
5. Publicar `k8s/managed-settings.prod.json` con el host y el token reales en Admin Settings >
   Claude Code > Managed settings, o como `managed-settings.json` por MDM. Si el certificado de
   la Route es de CA interna, agregar `NODE_EXTRA_CA_CERTS` con la ruta del certificado en las laptops.
6. Verificar: escribir un prompt y esperar hasta 60 s; el objeto aparece bajo `prompts/` en el bucket
   (`oc logs deploy/otel-collector` muestra errores de subida si los hay).

Sin ODF: crear a mano un Secret `prompts` (`AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`) y un
ConfigMap `prompts` (`BUCKET_HOST`, `BUCKET_PORT`, `BUCKET_NAME`) con los datos del S3 interno,
borrar el ObjectBucketClaim de `collector.yaml` y cambiar `SSL_CERT_FILE` por la CA de ese S3.

## Lab local

```bash
./lab.sh up     # colector en podman, puerto 4318
./lab.sh logs   # prompts capturados
./lab.sh down
```

En `~/.claude/settings.json`, el mismo bloque `env` de `k8s/managed-settings.prod.json` con
`OTEL_EXPORTER_OTLP_ENDPOINT=http://127.0.0.1:4318`, `OTEL_EXPORTER_OTLP_PROTOCOL=http/json` y sin header.

## Límites conocidos

- El token de ingesta viaja en managed settings y el usuario lo puede leer: frena tráfico ajeno, no a un empleado.
- Un usuario puede apagar la telemetría en su laptop solo si las variables no vienen de managed settings.
- Lo que esté en el lote de 60 s se pierde si el pod muere antes de subirlo.
- El chat de Claude Desktop y las sesiones de Claude Code en la nube no pasan por aquí.
- Retención del bucket: definirla con Cumplimiento (regla de lifecycle en NooBaa o en el S3 interno).
