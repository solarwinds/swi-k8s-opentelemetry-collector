{{/*
Create chart name and version as used by the chart label.
*/}}
{{- define "common.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{/*
Create a default fully qualified app name.
We truncate at 63 chars because some Kubernetes name fields are limited to this (by the DNS naming spec).
And depending on the resources the name is completed with an extension.
If release name contains chart name it will be used as a full name.
Usages: 
  no suffix: {{ include "common.fullname" . }}
  with suffix: {{ include "common.fullname" (tuple . "-node-collector") }}
  with custom max length: {{ include "common.fullname" (tuple . "-node-collector" 50) }}
*/}}
{{- define "common.fullname" -}}
{{- $context := . -}}
{{- $suffix := "" -}}
{{- $defaultMaxLength := 63 -}}
{{- $maxLength := $defaultMaxLength -}}
{{- if eq (kindOf .) "slice" -}}
  {{- $context = index . 0 -}}
  {{- $suffix = index . 1 | default "" -}}
  {{- if gt (len .) 2 -}}
    {{- $paramMax := index . 2 | default $defaultMaxLength -}}
    {{- $maxLength = sub $paramMax (len $suffix) -}}
  {{- else -}}
    {{- $maxLength = sub $defaultMaxLength (len $suffix) -}}
  {{- end -}}
{{- end -}}

{{- $maxLengthStr := printf "%d" $maxLength -}}
{{- $maxLengthInt := $maxLengthStr | atoi -}}
{{- $releaseNameMax := int (div $maxLengthInt 2) -}}
{{- $releaseName := $context.Release.Name | trunc $releaseNameMax | trimSuffix "-" -}}
{{- $result := "" -}}

{{- if $context.Values.fullnameOverride -}}
  {{- $result = $context.Values.fullnameOverride | trunc $maxLengthInt | trimSuffix "-" -}}
{{- else -}}
  {{- $name := default $context.Chart.Name $context.Values.nameOverride -}}
  {{- if contains $name $releaseName -}}
    {{- $result = $releaseName | trunc $maxLengthInt | trimSuffix "-" -}}
  {{- else -}}
    {{- $result = printf "%s-%s" $releaseName $name | trunc $maxLengthInt | trimSuffix "-" -}}
  {{- end -}}
{{- end -}}
{{- printf "%s%s" $result $suffix -}}
{{- end -}}

{{/*
Get cluster UID based on name and uid provided in .Values.cluster.
Usage:
  {{ include "common.cluster-uid" . }}
*/}}
{{- define "common.cluster-uid" -}}
{{ default .Values.cluster.name .Values.cluster.uid }}
{{- end -}}

{{/*
Common pod labels - those labels are included on every pod in the chart
*/}}
{{- define "common.pod-labels" -}}
{{- end -}}

{{/*
Common labels
*/}}
{{- define "common.labels" -}}
app.kubernetes.io/part-of: swo-k8s-collector
app.kubernetes.io/instance: {{ template "common.fullname" . }}
app.kubernetes.io/managed-by: {{ .Release.Name }}
{{- if .Chart.AppVersion }}
helm.sh/chart: {{ include "common.chart" . }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
swo.cloud.solarwinds.com/deployed-with-k8s-collector: "true"
{{- if .Values.commonLabels}}
{{ toYaml .Values.commonLabels }}
{{- end }}
{{- end -}}

{{/*
Common annotations
*/}}
{{- define "common.annotations" -}}
swo.cloud.solarwinds.com/cluster-uid: {{ (include "common.cluster-uid" .) }}
{{- end -}}

{{/*
Event which are considered as error
*/}}
{{- define "common.events-error-conditions" -}}
log.attributes["k8s.event.reason"] == "Failed"
or log.attributes["k8s.event.reason"] == "BackOff"
or log.attributes["k8s.event.reason"] == "FailedKillPod"
or log.attributes["k8s.event.reason"] == "FailedCreatePodContainer"
or log.attributes["k8s.event.reason"] == "NetworkNotReady"
or log.attributes["k8s.event.reason"] == "InspectFailed"
or log.attributes["k8s.event.reason"] == "ErrImageNeverPull"
or log.attributes["k8s.event.reason"] == "NodeNotReady"
or log.attributes["k8s.event.reason"] == "NodeNotSchedulable"
or log.attributes["k8s.event.reason"] == "KubeletSetupFailed"
or log.attributes["k8s.event.reason"] == "FailedAttachVolume"
or log.attributes["k8s.event.reason"] == "FailedMount"
or log.attributes["k8s.event.reason"] == "VolumeResizeFailed"
or log.attributes["k8s.event.reason"] == "FileSystemResizeFailed"
or log.attributes["k8s.event.reason"] == "FailedMapVolume"
or log.attributes["k8s.event.reason"] == "ContainerGCFailed"
or log.attributes["k8s.event.reason"] == "ImageGCFailed"
or log.attributes["k8s.event.reason"] == "FailedNodeAllocatableEnforcement"
or log.attributes["k8s.event.reason"] == "FailedCreatePodSandBox"
or log.attributes["k8s.event.reason"] == "FailedPodSandBoxStatus"
or log.attributes["k8s.event.reason"] == "FailedMountOnFilesystemMismatch"
or log.attributes["k8s.event.reason"] == "InvalidDiskCapacity"
or log.attributes["k8s.event.reason"] == "FreeDiskSpaceFailed"
or log.attributes["k8s.event.reason"] == "FailedSync"
or log.attributes["k8s.event.reason"] == "FailedValidation"
or log.attributes["k8s.event.reason"] == "FailedPostStartHook"
or log.attributes["k8s.event.reason"] == "FailedPreStopHook"
{{- end -}}

{{/*
Event which are considered as warning
*/}}
{{- define "common.events-warning-conditions" -}}
log.attributes["k8s.event.reason"] == "ProbeWarning"
or log.attributes["k8s.event.reason"] == "Unhealthy"
{{- end -}}

{{- define "common.k8s-instrumentation" -}}
auth_type: "serviceAccount"
passthrough: false
extract:
  metadata:
    - k8s.pod.name
    - k8s.deployment.name
    - k8s.replicaset.name
    - k8s.daemonset.name
    - k8s.job.name
    - k8s.cronjob.name
    - k8s.statefulset.name
    - k8s.node.name
pod_association:
  - sources:
      - from: resource_attribute
        name: k8s.pod.name
      - from: resource_attribute
        name: k8s.namespace.name
  - sources:
      - from: resource_attribute
        name: k8s.pod.ip
      - from: resource_attribute
        name: k8s.namespace.name
{{- end -}}


{{/*
Compare two duration strings (e.g., "5m", "2h", "30s").
Returns "true" if durationA > durationB, else "false".

Usage:
{{ include "durationGt" (tuple $durationA $durationB) }}
*/}}
{{- define "durationGt" -}}
{{ $durationA := index . 0 -}}
{{ $durationB := index . 1 -}}

{{- $now := now -}}
{{- $timeA := $now | mustDateModify (print "-" (trimAll "\"" $durationA)) | unixEpoch -}}
{{- $timeB := $now | mustDateModify (print "-" (trimAll "\"" $durationB)) | unixEpoch -}}
{{- if (lt $timeA $timeB) -}}
true
{{- else -}}
false
{{- end -}}
{{- end -}}

{{/*
common.image - Helper template to determine the image path based on various conditions.

Usage:
{{ include "common.image" (tuple $root $path $name $defaultTag) }}

Where:
- $root: The root context of the chart (usually passed as '.' from the calling template).
- $path: The path within .Values where the image information is located.
- $name: The key name for the image configuration.
- $defaultTag: (Optional) A default tag to use if no tag is specified in the image configuration.

Details:
- The template first takes $name and prepares the image path.
- It uses the repository and tag from the specified path in .Values, falling back to default values if necessary.

Example:
{{ include "common.image" (tuple . .Values.otel "image" "v1.0.0") }}
- This example uses "image" as the key for otel configurations, with default tag "v1.0.0".
*/}}
{{- define "common.image" -}}
{{- $root := index . 0 -}}
{{- $path := index . 1 -}}
{{- $name := index . 2 -}}

{{- $defaultTag := "" -}}

{{- if gt (len .) 3 -}}
  {{- $defaultTag = index . 3 -}}
{{- end -}}

{{- $valuesPath := index $path $name -}}
{{- $valuesRepository := index $valuesPath "repository" -}}
{{- if eq $valuesRepository "solarwinds/swi-opentelemetry-collector" -}}
  {{- $valuesRepository = "solarwinds/solarwinds-otel-collector" -}}
{{- end -}}
{{- $valuesTag := index $valuesPath "tag" -}}
{{- $repo := $valuesRepository | default "" -}}
{{- $tag := $valuesTag | default $defaultTag -}}
{{- if $tag -}}
  {{- printf "%s:%s" $repo $tag -}}
{{- else -}}
  {{- printf "%s" $repo -}}
{{- end -}}

{{- end -}}

{{/*
Define name for the Secret
*/}}
{{- define "common.secret" -}}
{{- if .Values.otel.api_token }}
{{- include "common.fullname" (tuple . "-secret") }}
{{- else }}
{{- "solarwinds-api-token" }}
{{- end }}
{{- end -}}

{{/*
Check the used filtering version

Usage:
{{ isDeprecatedFilterSyntax (.Values.otel.events.filter) }}
*/}}
{{- define "isDeprecatedFilterSyntax" -}}
{{- if . -}}
{{- if or (index . "include") (index . "exclude") -}}
true
{{- else -}}
false
{{- end -}}
{{- else -}}
false
{{- end -}}
{{- end -}}

{{- define "defaultDeprecatedLogsFilter" -}}
include:
  match_type: regexp
  # a log has to match all expressions in the list to be included
  # see https://github.com/google/re2/wiki/Syntax for regexp syntax
  record_attributes:
    # allow only system namespaces (kube-system, kube-public)
    - key: k8s.namespace.name
      value: ^kube-.*$
{{- end }}

{{- define "defaultLogsFilter" -}}
{{- end }}

{{/*
Get the log filter.
The filter is a merge from the default filter and the user defined one.
The default filter's syntax is chosen based on the syntax of the user defined filter.

Usage:
{{ include "logsFilter" . }}

Returns:
YAML with the filter.
*/}}
{{- define "logsFilter" -}}

{{- $defaultFilter := (include "defaultLogsFilter" .) -}}
{{- if eq (include "isDeprecatedFilterSyntax" .Values.otel.logs.filter) "true" -}}
{{- $defaultFilter = (include "defaultDeprecatedLogsFilter" .) -}}
{{- end -}}

{{- $filter := dict -}}
{{- if .Values.otel.logs.filter -}}
{{- $filter = deepCopy .Values.otel.logs.filter -}}
{{- end -}}

{{- if or $defaultFilter $filter -}}
{{- merge $filter (fromYaml $defaultFilter) | toYaml -}}
{{- end -}}

{{- end -}}

{{/*
Check whether the SWI endpoint check is enabled

Usage:
{{ isSwiEndpointCheckEnabled . }}
*/}}
{{- define "isSwiEndpointCheckEnabled" -}}
{{- ternary "true" "" (and .Values.otel.swi_endpoint_check.enabled (ternary true .Values.otel.metrics.swi_endpoint_check (eq .Values.otel.metrics.swi_endpoint_check nil))) -}}
{{- end -}}


{{/*
Check whether namespace filter is enabled

Usage:
{{- if eq (include "isNamespacesFilterEnabled" .) "true" }}
*/}}
{{- define "isNamespacesFilterEnabled" -}}
{{- if or (not (empty .Values.cluster.filter.exclude_namespaces)) (not (empty .Values.cluster.filter.exclude_namespaces_regex)) (not (empty .Values.cluster.filter.include_namespaces)) (not (empty .Values.cluster.filter.include_namespaces_regex)) -}}
true
{{- else -}}
false
{{- end -}}
{{- end -}}

{{/*
Returns namespace filters in filter processor's format

Usage:
{{- include "namespacesFilter" . | nindent 8 }}
*/}}
{{- define "namespacesFilter" -}}
{{- range .Values.cluster.filter.exclude_namespaces }}
- resource.attributes["k8s.namespace.name"] == "{{ . }}"
{{- end }}
{{- range .Values.cluster.filter.exclude_namespaces_regex }}
- IsMatch(resource.attributes["k8s.namespace.name"], "{{ . }}")
{{- end }}
# include namespaces have to be merged to one condition with ORs
{{- if or (not (empty .Values.cluster.filter.include_namespaces)) (not (empty .Values.cluster.filter.include_namespaces_regex)) -}}
{{- $conditions := list }}
{{- range .Values.cluster.filter.include_namespaces }}
  {{- $value := . }}
  {{- $condition := printf `resource.attributes["k8s.namespace.name"] == "%s"` $value }}
  {{- $conditions = append $conditions $condition }}
{{- end }}
{{- range .Values.cluster.filter.include_namespaces_regex }}
  {{- $value := . }}
  {{- $condition := printf `IsMatch(resource.attributes["k8s.namespace.name"], "%s")` $value }}
  {{- $conditions = append $conditions $condition }}
{{- end }}
{{- $conditions = append $conditions (printf `resource.attributes["k8s.namespace.name"] == nil`) }}
{{- $joinedConditions := join " or " $conditions }}
- not({{ $joinedConditions }}) 
{{- end -}}
{{- end -}}

{{/*
Returns namespace filters for relationship metrics (OBI)

Usage:
{{- include "namespacesFilterRelationships" . | nindent 8 }}
*/}}
{{- define "namespacesFilterRelationships" -}}
{{- range .Values.cluster.filter.exclude_namespaces }}
- resource.attributes["source.k8s.namespace.name"] == "{{ . }}" or resource.attributes["dest.k8s.namespace.name"] == "{{ . }}"
{{- end }}
{{- range .Values.cluster.filter.exclude_namespaces_regex }}
- IsMatch(resource.attributes["source.k8s.namespace.name"], "{{ . }}") or IsMatch(resource.attributes["dest.k8s.namespace.name"], "{{ . }}")
{{- end }}
# include namespaces have to be merged to one condition with ORs and ANDs
{{- if or (not (empty .Values.cluster.filter.include_namespaces)) (not (empty .Values.cluster.filter.include_namespaces_regex)) -}}
{{- $srcConditions := list }}
{{- $dstConditions := list }}
{{- range .Values.cluster.filter.include_namespaces }}
  {{- $value := . }}
  {{- $srcConditions = append $srcConditions (printf `resource.attributes["source.k8s.namespace.name"] == "%s"` $value) }}
  {{- $dstConditions = append $dstConditions (printf `resource.attributes["dest.k8s.namespace.name"] == "%s"` $value) }}
{{- end }}
{{- range .Values.cluster.filter.include_namespaces_regex }}
  {{- $value := . }}
  {{- $srcConditions = append $srcConditions (printf `IsMatch(resource.attributes["source.k8s.namespace.name"], "%s")` $value) }}
  {{- $dstConditions = append $dstConditions (printf `IsMatch(resource.attributes["dest.k8s.namespace.name"], "%s")` $value) }}
{{- end }}
{{- $srcJoined := join " or " $srcConditions }}
{{- $dstJoined := join " or " $dstConditions }}
- not(({{ $srcJoined }} and {{ $dstJoined }}) or ({{ $srcJoined }} and resource.attributes["dest.k8s.namespace.name"] == nil) or ({{ $dstJoined }} and resource.attributes["source.k8s.namespace.name"] == nil))
{{- end -}}
{{- end -}}

{{/*
Calculate max_staleness for cumulative_to_delta processor
If max_staleness is explicitly set, use it. Otherwise, default to thrice the scrape_interval
Input should be the Values object with prometheus configuration
Output will be a duration string like "120s", "4m", etc.
*/}}
{{- define "common.maxStaleness" -}}
{{- if .Values.otel.metrics.prometheus.max_staleness -}}
  {{- .Values.otel.metrics.prometheus.max_staleness -}}
{{- else -}}
  {{- include "common.tripleInterval" .Values.otel.metrics.prometheus.scrape_interval -}}
{{- end -}}
{{- end -}}

{{/*
Calculate max_staleness as thrice the scrape_interval
Input should be a duration string like "60s", "5m", etc.
Output will be the same format but tripled
*/}}
{{- define "common.tripleInterval" -}}
{{- $interval := . -}}
{{- if hasSuffix "s" $interval -}}
  {{- $num := $interval | trimSuffix "s" | int -}}
  {{- printf "%ds" (mul $num 3) -}}
{{- else if hasSuffix "m" $interval -}}
  {{- $num := $interval | trimSuffix "m" | int -}}
  {{- printf "%dm" (mul $num 3) -}}
{{- else if hasSuffix "h" $interval -}}
  {{- $num := $interval | trimSuffix "h" | int -}}
  {{- printf "%dh" (mul $num 3) -}}
{{- else -}}
  {{- /* Default case - assume seconds if no suffix */ -}}
  {{- $num := $interval | int -}}
  {{- printf "%ds" (mul $num 3) -}}
{{- end -}}
{{- end -}}

{{/*
Resolve the effective value of otel.logs.enabled.
- Explicit bool true/false → honour it directly.
- null + no ConfigMap                             → fresh install → false.
- null + ConfigMap exists, stamp absent           → old deployment (logs were on by default) → true.
- null + ConfigMap exists, stamp = "true"         → was old deployment, preserved → true.
- null + ConfigMap exists, stamp = "false"        → was new install, preserved → false.

When otel.logs.enabled is not explicitly set (null), the resolved value is read
from the VALUES_YAML blob in the previously-deployed values ConfigMap.  This
preserves the behaviour across upgrades:
  - Old cluster (values CM has enabled: true from old default) → logs stay on
  - New cluster after first deploy (values CM has resolved false)  → logs stay off
  - Fresh install (no values CM yet)                              → logs off (new default)

Usage:
{{- if include "isLogsEnabled" . }}
*/}}
{{- define "isLogsEnabled" -}}
{{- if kindIs "bool" .Values.otel.logs.enabled -}}
  {{- ternary "true" "false" .Values.otel.logs.enabled -}}
{{- else -}}
  {{- $valsCM := lookup "v1" "ConfigMap" .Release.Namespace (include "common.fullname" (tuple . "-values")) -}}
  {{- if $valsCM -}}
    {{- $prevValues := index $valsCM.data "VALUES_YAML" | b64dec | fromYaml -}}
    {{- if kindIs "bool" $prevValues.otel.logs.enabled -}}
      {{- ternary "true" "false" $prevValues.otel.logs.enabled -}}
    {{- end -}}
  {{- end -}}
{{- end -}}
{{- end -}}

{{- define "common.prometheus.relabelconfigs" -}}
metric_relabel_configs:
  - source_labels: [service_name]
    regex: (.+)
    target_label: job
    replacement: $1
    action: replace
  - regex: ^service_name$
    action: labeldrop
{{- end -}}

{{/*
Render the merged gateway collector configuration.
Merges gateway-collector-config.yaml (main pipelines) with gateway-collector-config-traces.yaml
(tail-sampling traces pipelines). $main wins on key conflicts.

Usage:
{{ include "common.gateway-config-file" . | indent 8 }}
*/}}
{{- define "common.gateway-config-file" -}}
{{- $main := tpl (.Files.Get "gateway-collector-config.yaml") . | fromYaml -}}
{{- $traces := tpl (.Files.Get "gateway-collector-config-traces.yaml") . | fromYaml -}}
{{- merge $main $traces | toYaml -}}
{{- end -}}

{{- define "common.swotelcol-collector-name-attribute" -}}
{{- if .Values.otel.swotelcol_entities.enabled }}
- key: sw.otelcol.collector.name
  value: ${SWOTELCOL_COLLECTOR_NAME}
  action: insert
- key: sw.otelcol.collector.entity_creation
  value: "on"
  action: insert
{{- end }}
{{- end -}}

{{/*
Custom CA for the OTEL endpoint (otel.tls_ca). Returns "true" when a CA is configured and TLS is not disabled.
*/}}
{{- define "common.otel-ca-enabled" -}}
{{- $ca := .Values.otel.tls_ca | default dict -}}
{{- if and $ca.configmap $ca.pem -}}
{{- fail "otel.tls_ca.configmap and otel.tls_ca.pem are both set, set only one of them" -}}
{{- end -}}
{{- if and $ca.pem (not (contains "-----BEGIN CERTIFICATE-----" $ca.pem)) -}}
{{- fail "otel.tls_ca.pem does not contain a PEM certificate (-----BEGIN CERTIFICATE-----)" -}}
{{- end -}}
{{- if and (or $ca.configmap $ca.pem) (not .Values.otel.tls_insecure) -}}
true
{{- end -}}
{{- end -}}

{{- define "common.otel-ca-configmap-name" -}}
{{- $ca := .Values.otel.tls_ca | default dict -}}
{{- if $ca.pem -}}
{{- include "common.fullname" (tuple . "-otel-ca") -}}
{{- else -}}
{{- $ca.configmap -}}
{{- end -}}
{{- end -}}

{{- define "common.otel-ca-configmap-key" -}}
{{- $ca := .Values.otel.tls_ca | default dict -}}
{{- if $ca.pem -}}
ca.crt
{{- else -}}
{{- $ca.configmap_key | default "ca.crt" -}}
{{- end -}}
{{- end -}}

{{/* Path of the CA file in the container. The Windows path is used when the context has isWindows set. */}}
{{- define "common.otel-ca-file" -}}
{{- if .isWindows -}}
c:\otel-ca\ca.crt
{{- else -}}
/otel-ca/ca.crt
{{- end -}}
{{- end -}}

{{/* Volume with the CA bundle, always mapped to the file name ca.crt. */}}
{{- define "common.otel-ca-volume" -}}
- name: otel-ca
  configMap:
    name: {{ include "common.otel-ca-configmap-name" . }}
    items:
      - key: {{ include "common.otel-ca-configmap-key" . }}
        path: ca.crt
{{- end -}}

{{- define "common.swotelcol-entities-extension" -}}
{{- if .Values.otel.swotelcol_entities.enabled }}
solarwinds:
  collector_name: ${SWOTELCOL_COLLECTOR_NAME}
  resource:
    sw.k8s.cluster.uid: ${CLUSTER_UID}
  grpc:
    endpoint: ${OTEL_ENVOY_ADDRESS}
    tls:
      insecure: ${OTEL_ENVOY_ADDRESS_TLS_INSECURE}
      insecure_skip_verify: ${OTEL_ENVOY_ADDRESS_TLS_INSECURE_SKIP_VERIFY}
{{- if eq (include "common.otel-ca-enabled" .) "true" }}
      ca_file: {{ include "common.otel-ca-file" . }}
{{- end }}
    headers:
      Authorization: "Bearer ${SOLARWINDS_API_TOKEN}"
{{- end }}
{{- end -}}
