{{- define "wiki-service.name" -}}
{{ .Chart.Name }}
{{- end }}

{{- define "wiki-service.fullname" -}}
{{- printf "%s-%s" .Chart.Name .Release.Name | trunc 63 | trimSuffix "-" -}}
{{- end }}

{{- define "wiki-service.labels" -}}
app.kubernetes.io/name: {{ include "wiki-service.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}
