{{- define "bootstrap.configMap" }}
---
apiVersion: v1
kind: ConfigMap
metadata:
  name: parent-values
  namespace: {{ .namespace }}
data:
  values.yaml: |-
    platform-service:
      workloadIdentityClientId: {{ .workloadIdentityClientId }}
      kubeit:
        env: {{ .prodOrNonprod }}
        region: {{ .region }}
        shortRegion: {{ .shortRegion }}
  {{- if .drShortRegion }}
        drShortRegion: {{ .drShortRegion }}
  {{- end }}
        clusterColour: {{ .clusterColour }}
        tenantName: {{ .tenantName }}
    workloadIdentityClientId: {{ .workloadIdentityClientId }}
    kubeit:
      env: {{ .prodOrNonprod }}
      region: {{ .region }}
      shortRegion: {{ .shortRegion }}
{{- if .drShortRegion }}
      drShortRegion: {{ .drShortRegion }}
{{- end }}
      clusterColour: {{ .clusterColour }}
      tenantName: {{ .tenantName }}
{{- end }}
