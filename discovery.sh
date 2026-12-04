#!/usr/bin/env bash
# Inventario de solo lectura del cluster antes de desplegar.
# Requiere oc con sesión abierta. Uso: ./discovery.sh | tee data/discovery-$(date +%F).txt
set -uo pipefail
command -v oc >/dev/null || { echo "falta oc: brew install openshift-cli"; exit 1; }
oc whoami >/dev/null 2>&1 || { echo "sin sesión: oc login primero"; exit 1; }
sec() { printf '\n== %s ==\n' "$1"; }

sec "Cluster"
oc whoami --show-server; oc get clusterversion 2>/dev/null | tail -1

sec "Dominio de Routes (define otel.<dominio>)"
oc get ingresses.config.openshift.io cluster -o jsonpath='{.spec.domain}{"\n"}' 2>/dev/null

sec "Bucket: StorageClass de NooBaa para el ObjectBucketClaim"
oc get storageclass 2>/dev/null | grep -i noobaa || echo "(sin NooBaa: usar un S3 interno, ver README)"

sec "Permisos del usuario actual"
for v in "create namespace" "create deployment -n prompts-monitoreo" "create route -n prompts-monitoreo" \
         "create obc -n prompts-monitoreo" "create networkpolicy -n prompts-monitoreo"; do
  printf '%-44s %s\n' "$v" "$(oc auth can-i $v 2>/dev/null)"
done

sec "Certificado del router (si es de CA interna, va en NODE_EXTRA_CA_CERTS)"
oc get ingresscontroller default -n openshift-ingress-operator -o jsonpath='{.spec.defaultCertificate.name}{"\n"}' 2>/dev/null || echo "(sin permiso)"
