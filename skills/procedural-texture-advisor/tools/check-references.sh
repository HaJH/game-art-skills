#!/usr/bin/env bash
# Checks every node-looking name in references/ against node-index.txt.
#
#   ./tools/check-references.sh
#
# The skill tells its reader to verify names before writing them down; this applies the same
# check to the skill's own prose. Backticked lower_snake_case tokens are treated as node names.
# Names that are deliberately cited as not existing, and words that are parameters or files
# rather than nodes, are listed below so a real miss stands out.
set -uo pipefail

here="$(dirname "$0")/.."
index="$here/node-index.txt"

# Cited precisely because they do not exist, plus non-node tokens that match the shape.
allow="flow_map polar_transform multi_directional_warp non_uniform_directional_warp
node_index io_index generate_node_index generate_io_index
pattern_input vector_map_input scale_map_input color_map_input mask_map_input
input_graph output_name output_format output_path output_bit_depth output_colorspace
set_value use_preset input_graph_output input_graph_output_usage set_output_bit_depth
set_output_format inputs_path
world_space_normals ambient_occlusion_map normal_map height_map
patterntype patternsize patternsuppl paramset addnode
substance_graph node_graph vfx_material_advisor game_vfx_cookbook comfyui_advisor
procedural_texture_advisor baked_textures asset_creation
value_processor pixel_processor fx_map
vector_map blend_switch grunge_map"

# Collapse the newlines above to single spaces so the membership test below can match.
allow=" $(echo $allow) "

missing=0
for name in $(grep -ohE '`[a-z][a-z0-9]*(_[a-z0-9]+)+`' "$here"/references/*.md "$here"/SKILL.md \
              | tr -d '`' | sort -u); do
  case "$allow" in *" $name "*) continue ;; esac
  kind="$(awk -F'\t' -v n="$name" 'tolower($2)==tolower(n){printf "%s ", $1}' "$index")"
  if [ -z "$kind" ]; then
    printf 'MISSING  %s\n' "$name"
    missing=$((missing + 1))
  fi
done

if [ "$missing" -eq 0 ]; then
  echo "all node names in references/ resolve against node-index.txt"
else
  echo "$missing name(s) do not resolve -- fix the prose or add to the allow list"
fi
exit "$missing"
