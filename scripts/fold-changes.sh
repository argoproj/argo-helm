#!/usr/bin/env bash
set -euo pipefail

shopt -s nullglob

for changes_dir in charts/*/changes; do
  fragments=("${changes_dir}"/*.yaml)
  [[ ${#fragments[@]} -gt 0 ]] || continue
  chart_dir="${changes_dir%/changes}"
  chart_yaml="${chart_dir}/Chart.yaml"

  bumps=$(yq ea -N '.bump' "${fragments[@]}")
  current=$(yq '.version' "${chart_yaml}")
  # Bash arithmetic reads a name in its operands as a variable, evaluates that variable's
  # value in turn and runs $(...) in an array subscript, so only digits may reach $((...)).
  if [[ ! ${current} =~ ^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$ ]]; then
    echo "::error file=${chart_yaml}::version must be MAJOR.MINOR.PATCH to fold change fragments into it." >&2
    exit 1
  fi
  IFS=. read -r major minor patch <<< "${current}"
  if grep -qx major <<< "${bumps}"; then
    major=$((major + 1)); minor=0; patch=0
  elif grep -qx minor <<< "${bumps}"; then
    minor=$((minor + 1)); patch=0
  else
    patch=$((patch + 1))
  fi
  version="${major}.${minor}.${patch}"

  sed -i "s/^version:.*/version: ${version}/" "${chart_yaml}"
  # The changes annotation is the last key in every Chart.yaml.
  sed -i '/^  artifacthub.io\/changes: |/,$ d' "${chart_yaml}"
  {
    echo "  artifacthub.io/changes: |"
    yq ea '[{"kind": .kind, "description": .description}]' "${fragments[@]}" | sed 's/^/    /'
  } >> "${chart_yaml}"

  # helm-docs copies the heading into README.md verbatim, so both files get the same edit.
  sed -i "s/^### NEXT$/### ${version}/" "${chart_dir}/README.md.gotmpl" "${chart_dir}/README.md"

  rm "${fragments[@]}"
  echo "${chart_dir}: ${version}"
done
