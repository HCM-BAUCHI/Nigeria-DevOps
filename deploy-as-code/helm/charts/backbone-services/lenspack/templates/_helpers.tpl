{{/*
Environment overrides. Argo CD passes the whole environments/<env>.yaml as a values file to every backbone chart,
so this chart's settings live under a "lenspack:" key there (top-level keys would leak into the other charts).
Merges .Values.lenspack over the chart defaults; included at the top of every template (idempotent). Same as the
superset chart's superset.applyEnvOverrides.
*/}}
{{- define "lenspack.applyEnvOverrides" -}}
{{- if and (hasKey .Values "lenspack") (kindIs "map" .Values.lenspack) -}}
{{- $_ := set . "Values" (mergeOverwrite (deepCopy .Values) .Values.lenspack) -}}
{{- end -}}
{{- end }}

{{/*
Lenspack's superset.yaml: the config values, plus what the chart decides (port, path, state). With one pack, the
datasets come from lenspack.datasets (required). With several (config.packs), each pack lists its own datasets, and
Lenspack refuses a top-level list as well, so lenspack.datasets must be empty, and the top-level overlay keeps only panel.
*/}}
{{- define "lenspack.config" -}}
{{- $config := deepCopy (.Values.config | default dict) -}}
{{- $chart := dict "host" "0.0.0.0" "port" (int .Values.port) "publicPath" .Values.publicPath "state" "/data/superset-boards.json" "superset" (dict "url" .Values.supersetUrl "username" .Values.serviceUser) -}}
{{- if $config.packs -}}
{{- if .Values.datasets }}{{ fail "lenspack.datasets: with config.packs, list each pack's datasets under its packs entry, not here" }}{{ end -}}
{{- /* each pack has its own overlay; the top level keeps only panel (the chart's default overlay would stop the start) */ -}}
{{- $panel := (get ($config.overlay | default dict) "panel") -}}
{{- $_ := unset $config "overlay" -}}
{{- if $panel }}{{ $_ := set $config "overlay" (dict "panel" $panel) }}{{ end -}}
{{- else -}}
{{- $_ := set $chart "datasets" (required "lenspack.datasets: name the Superset datasets before enabling" (.Values.datasets | default nil)) -}}
{{- end -}}
{{- toYaml (mergeOverwrite $config $chart) -}}
{{- end }}
