{{- define "bootstrap.allManifests" }}

# Generate all manifests for specified environment

{{- /* Capture top level values: those provided by KubeIT and defaults */}}

{{- $values := .Values }}
{{- $tenantName := $values.tenantName }}
{{- $serviceAccount := (print $values.tenantName  "-flux-sa") }}
{{- $prodOrNonprod := $values.env }}

# Tenant: {{ $tenantName  }}
# Prod/NonProd: {{ $prodOrNonprod }}
# Short Region: {{ $values.shortRegion }}
# Cluster Colour: {{ $values.clusterColour }}


{{- /* Change scope to prod or nonprod depending on KubeIT provided values */}}
{{ with index .Values $prodOrNonprod }}

{{- /* Save values provided only at prod/nonprod level and defaults */}}
{{- $fluxSshKeyVaultUrl := (.fluxSshKeyVaultUrl | default $values.fluxSshKeyVaultUrl) }}
{{- $branch := (.branch | default $values.branch) }}
{{- $workloadIdentityClientId := .workloadIdentityClientId }}
{{- if $values.drShortRegion }}
{{- $workloadIdentityClientId = default .workloadIdentityClientId .drWorkloadIdentityClientId }}
{{- end }}

{{- /* Boolean defaults suck */}}
{{- $defaultUseImageAutomation := (hasKey . "useImageAutomation" | ternary .useImageAutomation $values.useImageAutomation) }}
{{- $useServiceMeshChartHelmRepository := (hasKey . "useServiceMeshChartHelmRepository" | ternary .useServiceMeshChartHelmRepository $values.useServiceMeshChartHelmRepository) }}

{{- /* Loop through all namespaces deployed to provided region and cluster colour*/}}
{{ range .environments }}
{{- if and
  (eq (.shortRegion|default $values.shortRegion) $values.shortRegion)
  (eq (.clusterColour|default $values.clusterColour) $values.clusterColour)
}}
{{- $repoURL := print "ssh://" (.repoURL | default $values.repoURL) | replace "https://github.com" "git@github.com" | replace ":v3" "/v3" }}
{{- $useWorkloadIdentityID := .workloadIdentityClientId | default $workloadIdentityClientId }}
{{- if $values.drShortRegion }}
{{- $useWorkloadIdentityID = default .workloadIdentityClientId .drWorkloadIdentityClientId | default $workloadIdentityClientId }}
{{- end }}

{{- /* Dictionary of required values for templates*/}}
{{- $context := (dict
  "clusterColour" $values.clusterColour
  "tenantName" $tenantName
  "repoURL" $repoURL
  "workloadIdentityClientId" $useWorkloadIdentityID
  "branch" (.branch | default $branch)
  "prodOrNonprod" $prodOrNonprod
  "shortRegion" $values.shortRegion
  "drShortRegion" $values.drShortRegion
  "region" $values.region
  "serviceAccount" $serviceAccount
  "fluxSshKeyVaultUrl" $fluxSshKeyVaultUrl
  "namespace" .namespace
  "path" .path
  "pathTemplate" $values.pathTemplate
  "fluxSshSecretNameTemplate" ($values.fluxSshSecretNameTemplate | default "gitops-repo-key")
  "gitRepoNameTemplate" ( $values.gitRepoNameTemplate | default "tenant" )
  "kustomizationNameTemplate" ( $values.kustomizationNameTemplate | default "tenant")
  "capabilities" $.Capabilities
  "Template" $.Template)
}}
  
{{- include "bootstrap.gitRepository" $context }}


{{- include "bootstrap.kustomization" $context }}

{{- if (hasKey . "useServiceMeshChartHelmRepository" | ternary .useServiceMeshChartHelmRepository $useServiceMeshChartHelmRepository) }}
{{- include "bootstrap.serviceMeshChartHelmRepository" $context }}
{{- end }}

{{- if (hasKey . "useImageAutomation" | ternary .useImageAutomation $defaultUseImageAutomation) }}
{{- include "bootstrap.imageAutomation" $context -}}
{{- end }}

{{- include "bootstrap.sshKeySecrets" $context }}

{{- include "bootstrap.configMap" $context }}

{{ end }}
{{ end }}

{{ end }}
{{ end }}
