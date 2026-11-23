#!/usr/bin/env python3
"""Standalone GLB renderer - no game scene needed."""
from __future__ import annotations

import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))
import numpy as np

# Use the actual GLTF converter approach
def render_glb_simple(glb_path: Path, out_path: Path, cam_dist: float = 5.0, cam_angle: float = 45.0) -> None:
    """Use Godot headless to render a single GLB with a simple scene."""
    script = f'''
extends SceneTree

const GLB := preload("res://scripts/glb.gd")

func _initialize() -> void:
    var root = Node3D.new()
    add_child(root)
    
    # Camera
    var cam = Camera3D.new()
    cam.position = Vector3(0, 3, {cam_dist})
    cam.look_at(Vector3(0, 1.5, 0))
    root.add_child(cam)
    current_scene = cam
    
    # Light
    var light = DirectionalLight3D.new()
    light.light_energy = 2.0
    light.rotation = Vector3(-0.785, 0.785, 0)
    root.add_child(light)
    
    # Ambient
    var env = WorldEnvironment.new()
    env.environment = Environment.new()
    env.environment.background_mode = Environment.BACKGROUND_COLOR
    env.environment.background_color = Color(0.07, 0.08, 0.1)
    root.add_child(env)
    
    # Load model
    var model = GLB.instance("{glb_path.as_posix().replace('/home/asreonn/uwu/Scripts/games/godot/project-TD', 'res://assets')}")
    model.scale = Vector3.ONE * 0.72
    root.add_child(model)
    
    # Apply tower body shader
    var mat = ShaderMaterial.new()
    mat.shader = preload("res://shaders/tower_body.gdshader")
    for mi in model.find_children("*", "MeshInstance3D", true, false):
        mi.material_override = mat
        mi.set_instance_shader_parameter("rune_color", Color(0.85, 0.8, 0.7))
        mi.set_instance_shader_parameter("glow", 0.5)
    
    await get_tree().process_frame
    await RenderingServer.frame_post_draw
    
    var img = get_viewport().get_texture().get_image()
    img.save_png("{out_path.as_posix()}")
    print("RENDERED: {out_path.name}")
    quit(0)
'''
    script_path = Path("/tmp/render_single.gd")
    script_path.write_text(script)
    
    import subprocess
    result = subprocess.run([
        "godot", "--headless", "--path", str(Path(__file__).resolve().parents[2]),
        "--script", str(script_path)
    ], capture_output=True, text=True, timeout=60)
    
    if result.returncode != 0:
        print(f"Render failed for {glb_path.name}: {result.stderr[:200]}")

if __name__ == "__main__":
    if len(sys.argv) < 3:
        print("Usage: python3 render_simple.py <glb_path> <out_path>")
        sys.exit(1)
    render_glb_simple(Path(sys.argv[1]), Path(sys.argv[2]))