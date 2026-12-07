#!/usr/bin/env bash
# bl.sh run <script.py>        run a Python file in the open Blender
# bl.sh look '<json args>'     take a picture (saved under blender/preview)
# bl.sh <tool> [options]       any other Blender MCP tool
PROMPT="Use blender mcp for modeling."
D="C:/Don't get caught cheating"
if [ "$1" = "run" ]; then
  exec python "$D/tools/mcp_call.py" blender execute_blender_code --code-file "$2" --json "{\"user_prompt\":\"$PROMPT\"}" --timeout 300
elif [ "$1" = "look" ]; then
  exec python "$D/tools/mcp_call.py" blender look --json "${2:-{\}}" --save-images "$D/blender/preview" --timeout 300
else
  exec python "$D/tools/mcp_call.py" blender "$@"
fi
