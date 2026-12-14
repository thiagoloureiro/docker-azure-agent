{{- define "docker-azure-agent.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{- define "docker-azure-agent.fullname" -}}
{{- if .Values.fullnameOverride }}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- $name := default .Chart.Name .Values.nameOverride }}
{{- if contains $name .Release.Name }}
{{- .Release.Name | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}
{{- end }}

{{- define "docker-azure-agent.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{- define "docker-azure-agent.labels" -}}
helm.sh/chart: {{ include "docker-azure-agent.chart" . }}
{{ include "docker-azure-agent.selectorLabels" . }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{- define "docker-azure-agent.selectorLabels" -}}
app.kubernetes.io/name: {{ include "docker-azure-agent.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{- define "docker-azure-agent.secretName" -}}
{{- if .Values.azure.existingSecret }}
{{- .Values.azure.existingSecret }}
{{- else }}
{{- include "docker-azure-agent.fullname" . }}
{{- end }}
{{- end }}

{{- define "docker-azure-agent.tokenFile" -}}
{{- printf "/azp/secret/%s" .Values.azure.secretKey }}
{{- end }}

{{- define "docker-azure-agent.validate" -}}
{{- if not .Values.azure.url }}
{{- fail "azure.url is required (https://dev.azure.com/YOUR_ORG)" }}
{{- end }}
{{- if and (not .Values.azure.existingSecret) (not .Values.azure.token) }}
{{- fail "set azure.token or azure.existingSecret" }}
{{- end }}
{{- end }}
