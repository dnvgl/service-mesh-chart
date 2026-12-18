# Flux Bootstrap Helm Chart

The Bootstrap Chart is designed to generate all necessary manifests for a specified environment. It captures top-level values provided by KubeIT and defaults, and dynamically adjusts configurations based on the environment (prod or nonprod/ green or blue).

## Prerequisites

- Kubernetes 1.16+
- Helm 3.0+
- KubeIT 3.0+ if chart version =>0.3.1

## Installation


To use the Flux Bootstrap Chart as a library chart, you need to reference it via Helm chart dependency and include the template in your main chart.

### Step 1: Add Dependency

In your main chart's Chart.yaml, add the Bootstrap Chart as a dependency:

```
dependencies:
  - name: flux-bootstrap
    version: "0.1.2"
    repository: "https://dnvgl.github.io/service-mesh-chart"

```

### Step 2: Include Template
In your main chart's template file, reference the Bootstrap Chart's template:

# Generate all manifests for specified environment

all-manifests.yaml
```
{{- include "bootstrap.allManifests" . }}
```

## Configuration

The chart is configured using a values.yaml file. Below is an example configuration:

```
## KubeIT top level values
env: nonprod
region: eastus2
dnsDomain: "kubeit.dnv.com"
clusterSubdomain: "nonprod002"
clusterColour: "blue"
ingressType: "internal"
shortRegion: eus2               # it would be kept original value even for DR scenario, it decides which applications should be boostraped
drShortRegion: swc              # optional, it is set only for DR scenario when the cluster is deployed in DR region different than the original region
tenantName: <tenant>
targetRevision: main
repoURL: <repoUrl>
networkPlugin: azure
tenantMultiRegion: false
managementNamespace: "management-<tenant>"

## Flux-bootstrap values
pathTemplate: "{{ print `./gitops/` .prodOrNonprod `/` .namespace }}"

## Tenant environment values
nonprod:
  workloadIdentityClientId: xxxx-xxx-xxx-xxxx-xxxx     # optional
  drWorkloadIdentityClientId: xxxx-xxx-xxx-xxxx-xxxx   # optional, it would be used if drShortRegion is set
  environments:
  - namespace: spi-dev
    shortRegion: eus2
    clusterColour: green
    workloadIdentityClientId: xxxx-xxx-xxx-xxxx-xxxx   # optional if set on whole nonprod level
    drWorkloadIdentityClientId: xxxx-xxx-xxx-xxxx-xxxx # optional, it would be used if drShortRegion is set

prod:
  workloadIdentityClientId: xxxx-xxx-xxx-xxxx-xxxx     # optional
  drWorkloadIdentityClientId: xxxx-xxx-xxx-xxxx-xxxx   # optional, it would be used if drShortRegion is set
  environments:
  - namespace: spi-prod
    shortRegion: eus2
    clusterColour: blue
    workloadIdentityClientId: xxxx-xxx-xxx-xxxx-xxxx   # optional if set on whole prod level
    drWorkloadIdentityClientId: xxxx-xxx-xxx-xxxx-xxxx # optional, it would be used if drShortRegion is set
```

`workloadIdentityClientId` must be set on `nonprod`/`prod` level or on each environment level.
Value on environment level will override the value set on `nonprod`/`prod` level.

`drWorkloadIdentityClientId` may be set set on `nonprod`/`prod` level or on each environment level.
It will be used if `drShortRegion` is set.
Value on environment level will override the value set on `nonprod`/`prod` level.

## Template Structure

The main template file `all-manifests.tpl` includes the following section:

1. Top-level Values: Captures values provided by KubeIT passed via ArgoCD
2. Environment-Specific Values: Adjusts scope based on the environment (prod or nonprod)
3. Sub-templates: Includes sub-templates such as gitRepository, kustomization, serviceMeshChartHelmRepository, imageAutomation and sshKeySecrets

## Parent values passed to platform-service chart

Starting from version 0.4.0, the Flux Bootstrap Chart passes the following values to the platform-service chart as `parent-values` configMap:

```yaml
---
apiVersion: v1
kind: ConfigMap
metadata:
  name: parent-values
  namespace: {{ .namespace }}
data:
  values.yaml: |-
    # platform-service used as dependency helm chart
    platform-service:
      # WorkLoad Indetity Client ID is set based on workloadIdentityClientId
      # for DR scenario, if drShortRegion is setup and and drWorkloadIdentityClientId is set, then workloadIdentityClientId is set to drWorkloadIdentityClientId value
      workloadIdentityClientId: {{ .workloadIdentityClientId }}
      kubeit:
        env: {{ .env }}
        region: {{ .region }}
        shortRegion: {{ .shortRegion }}
        drShortRegion: {{ .drShortRegion }}
        clusterColour: {{ .clusterColour }}
        tenantName: {{ .tenantName }}
    # platform-service not used as dependency helm chart
    workloadIdentityClientId: {{ .workloadIdentityClientId }}
    kubeit:
      env: {{ .env }}
      region: {{ .region }}
      shortRegion: {{ .shortRegion }}
      drShortRegion: {{ .drShortRegion }}
      clusterColour: {{ .clusterColour }}
      tenantName: {{ .tenantName }}
```

Usage of `parent-values` configMap in `kind:helmrelease`:

```yaml
apiVersion: helm.toolkit.fluxcd.io/v2
kind: HelmRelease
metadata:
  name: example-api
  namespace: <tenant namespace>
spec:
...
  valuesFrom:
    - kind: ConfigMap
      name: parent-values
      optional: true         # do not fail if the configmap is not found
```

`spec.valuesFrom` has lower precedence than values defined in the HelmRelease `spec.values`.
