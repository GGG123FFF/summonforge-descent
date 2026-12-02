#!/bin/bash
cd "$(dirname "$0")"
chmod +x linux/godot
exec linux/godot --path project
