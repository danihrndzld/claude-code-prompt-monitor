# Requerimientos a Sistemas: OpenShift on-premise

Lo que hay que pedir a Sistemas para guardar los prompts de Claude Code en un bucket con
`oc apply -k k8s/base`. Todo queda dentro del banco; el bucket usa la API S3 de ODF (NooBaa)
o de un S3 interno, no AWS.

| Qué | Detalle |
|---|---|
| Namespace `prompts-monitoreo` | Colector con 2 réplicas de 100m CPU y 512 Mi |
| Bucket | ObjectBucketClaim sobre la StorageClass de NooBaa (`openshift-storage.noobaa.io`). Sin ODF: un bucket del S3 interno con access key, secret key y endpoint |
| Route con TLS | `otel.<dominio>` con DNS al router del cluster |
| Certificado | De la CA interna y confiable para el sistema operativo de las laptops |
| Registry interno | Espejo de `docker.io/otel/opentelemetry-collector-contrib:0.145.0` |
| Red | Laptops al router del cluster por 443. El colector no sale a internet |
| Permisos | Crear Deployment, Route, OBC, Secret y NetworkPolicy en el namespace |
| Retención | Regla de lifecycle del bucket; el plazo lo fija Cumplimiento |

`./discovery.sh` con `oc` logueado muestra el dominio de Routes y si el cluster tiene NooBaa.
