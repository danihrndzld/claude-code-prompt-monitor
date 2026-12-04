# Requerimientos a Sistemas: OpenShift on-premise

Lo mínimo que hay que pedir a Sistemas para registrar los prompts de Claude Code con
`oc apply -k k8s/base`. Todo queda dentro del cluster; nada sale a la nube.

| Qué | Detalle |
|---|---|
| Namespace `prompts-monitoreo` | Cuota chica: colector 100m CPU y 512 Mi; `prompt-logger` 2 réplicas de 50m y 128 Mi |
| Volumen | PVC `prompts-data` de 50 Gi en una StorageClass RWO. Los prompts quedan en JSONL, rotados a 256 MB y 30 días |
| 2 Routes con TLS | `otel.<dominio>` y `prompt-logger.<dominio>`, con DNS al router del cluster |
| Certificado | De la CA interna y confiable para el sistema operativo de las laptops |
| Registry interno | Espejo de `docker.io/otel/opentelemetry-collector-contrib:0.145.0` y un repo para la imagen `prompt-logger` de `Containerfile` |
| Red | Laptops al router del cluster por 443. El colector no sale a internet |
| Permisos | Rol para `oc apply -k` en el namespace y crear el Secret de tokens |

`./discovery.sh` con `oc` logueado muestra la StorageClass y el dominio de Routes del cluster,
que son los dos valores a fijar antes de aplicar.

## Si piden bucket en vez de volumen

`k8s/overlays/loki` guarda en un bucket S3 on-premise (ODF/NooBaa o un S3 interno, no AWS)
con 90 días de retención. Suma el Loki Operator, ODF o un S3 interno y cerca de 7 vCPU y
17 Gi para un LokiStack `1x.pico`. Pedirlo solo si Cumplimiento exige más de 30 días o
consulta por LogQL.
