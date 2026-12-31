#!/usr/bin/env bash
#
# Tests the ProcedureAnimations class the plugin generates into workspaces, outside of
# Minecraft. Also checks that all generators ship the same copy of it.
#
set -euo pipefail

MCREATOR_HOME="${MCREATOR_HOME:-C:/Program Files/Pylo/MCreator}"
JDK="$MCREATOR_HOME/jdk/bin"
cd "$(dirname "${BASH_SOURCE[0]}")/.."

OUT=build/tools/procedure-animations
rm -rf "$OUT"; mkdir -p "$OUT"

first=""
for template in src/main/resources/*/templates/aentity/procedure_animations.java.ftl; do
  first="${first:-$template}"
  diff --strip-trailing-cr -q "$first" "$template"
done

# The template only uses FreeMarker for its package and formatter comments
grep -v '^<#--\|^package ' "$first" > "$OUT/ProcedureAnimations.java"
"$JDK/javac" -d "$OUT" "$OUT/ProcedureAnimations.java" tools/TestProcedureAnimations.java
"$JDK/java" -cp "$OUT" TestProcedureAnimations
