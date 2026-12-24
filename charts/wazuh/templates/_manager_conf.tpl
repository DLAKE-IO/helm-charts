{{/*
XML for a map of values: maps nest, lists repeat the element, booleans become yes or no. Every element takes
its own line, because the entrypoint of the image edits the file with sed.
*/}}
{{- define "wazuh.toXml" -}}
{{- $elements := list -}}
{{- range $name, $value := . -}}
{{- range kindIs "slice" $value | ternary $value (list $value) -}}
{{- $content := toString . -}}
{{- if kindIs "map" . -}}
{{- $content = printf "\n%s\n" (include "wazuh.toXml" . | indent 2) -}}
{{- else if kindIs "bool" . -}}
{{- $content = ternary "yes" "no" . -}}
{{- else if kindIs "float64" . -}}
{{- /* toString prints large numbers as 1.31072e+05 */ -}}
{{- $content = toJson . -}}
{{- end -}}
{{- $elements = append $elements (printf "<%s>%s</%s>" $name $content $name) -}}
{{- end -}}
{{- end -}}
{{- join "\n" $elements -}}
{{- end -}}

{{/*
wazuh-manager.conf of a node type: the connections between the components, with wazuh.config on top. The
empty elements have to be there: the entrypoint of the image fills in the node name and the cluster key.
Usage: include "wazuh.manager.conf" (dict "root" . "type" "master")
*/}}
{{- define "wazuh.manager.conf" -}}
{{- $values := .root.Values -}}
{{- $fullname := include "wazuh.fullname" .root -}}
{{- $config := dict
  "cluster" (dict
    "name" "wazuh"
    "node_name" ""
    "node_type" .type
    "key" ""
    "bind_addr" "0.0.0.0"
    "port" $values.wazuh.service.port
    "nodes" (dict "node" (printf "%s-manager-master-0.%s-manager-cluster" $fullname $fullname)))
  "indexer" (dict
    "hosts" (dict "host" (include "wazuh.indexer.url" .root))
    "ssl" (dict "certificate_authorities" (dict "ca" "/etc/wazuh-manager/certs/indexer-ca.pem")))
-}}
{{- if $values.global.dualStack.enabled -}}
{{- $config = merge $config (dict
  "remote" (dict
    "https" (dict "bind_addr" "::" "dual_stack" true)
    "legacy" (dict "local_ip" "::" "ipv6" true))
  "auth" (dict "ipv6" true)) -}}
{{- end -}}
<wazuh_config>
{{ include "wazuh.toXml" (mergeOverwrite $config (deepCopy $values.wazuh.config)) | indent 2 }}
{{- with (index $values.wazuh .type).extraConf }}
{{ . | indent 2 }}
{{- end }}
</wazuh_config>
{{- end -}}
