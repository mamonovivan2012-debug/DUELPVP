#!/usr/bin/env python3
"""Static sanity checks for Arena Duel resources (does not replace Godot import/parse tests)."""
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[1]
errors = []

# A Git LFS pointer is not a usable Godot texture/model/audio resource.
binary_exts = {'.png', '.jpg', '.jpeg', '.glb', '.wav'}
for path in ROOT.rglob('*'):
    if path.is_file() and path.suffix.lower() in binary_exts:
        try:
            if path.read_bytes()[:80].startswith(b'version https://git-lfs.github.com/spec/v1'):
                errors.append(f'Unhydrated Git LFS pointer: {path.relative_to(ROOT)} (run: git lfs pull)')
        except OSError as exc:
            errors.append(f'Cannot read asset {path.relative_to(ROOT)}: {exc}')
script = ROOT / 'scripts/main.gd'
scene = ROOT / 'scenes/main.tscn'
project = ROOT / 'project.godot'
shaders = (ROOT / 'shaders' / 'fighter_surface.gdshader', ROOT / 'shaders' / 'void_prince.gdshader')
for path in (script, scene, project, *shaders):
    if not path.is_file():
        errors.append(f'Missing required file: {path.relative_to(ROOT)}')

view_script = ROOT / 'scripts' / 'view3d.gd'
if view_script.exists():
    view_text = view_script.read_text(encoding='utf-8')
    for resource in re.findall(r'(?:preload|load)\("res://([^"]+)"\)', view_text):
        if not (ROOT / resource).is_file():
            errors.append(f'Missing 3D view resource: res://{resource}')

if script.exists():
    text = script.read_text(encoding='utf-8')
    for resource in re.findall(r'(?:preload|load)\("res://([^"]+)"\)', text):
        if not (ROOT / resource).is_file():
            errors.append(f'Missing referenced resource: res://{resource}')
    for required in ('func _draw_fighter_sprite', 'func _update_dark_zones', 'func _p1_attack_pressed', 'func _p2_attack_pressed', 'func _setup_fighter_sprites', 'func _sync_fighter_sprites'):
        if required not in text:
            errors.append(f'Missing expected function: {required}')
    # Enforce explicit return types for every project function.
    for line_no, line in enumerate(text.splitlines(), 1):
        if line.startswith('func ') and ' -> ' not in line:
            errors.append(f'Function is missing an explicit return type at line {line_no}: {line}')
    if '_sync_fighter_sprites(Time.get_ticks_msec() * 0.001)' not in text:
        errors.append('Fighter Sprite2D synchronization is not called from the game loop/start flow')
    for required in ('func _show_tutorial_page', 'func _next_tutorial_page', 'func _open_codex', 'func _show_codex_entry', 'tutorial_completed = bool', 'save.set_value("tutorial", "completed", tutorial_completed)', 'Soul wisps', 'hover_tween.tween_property'):
        if required not in text:
            errors.append(f'Missing ArenaDuel 1.0 feature marker: {required}')
    # Catch accidental duplicate local declarations within a function body.
    for match in re.finditer(r'^func ([^(]+)\(.*?(?=^func |\Z)', text, re.M | re.S):
        names = re.findall(r'^\s+var\s+([A-Za-z_]\w*)\s*:', match.group(0), re.M)
        duplicates = sorted({name for name in names if names.count(name) > 1})
        if duplicates:
            errors.append(f'Duplicate local declarations in {match.group(1)}: {", ".join(duplicates)}')
    if 'elif fx.kind == \"shadow_trail\"' in text and text.count('elif fx.kind == \"shadow_trail\"') > 1:
        errors.append('Duplicate shadow_trail drawing branch detected')
    if 'elif fx.kind == \"shadow_burst\"' in text and text.count('elif fx.kind == \"shadow_burst\"') > 1:
        errors.append('Duplicate shadow_burst drawing branch detected')
    # Check delimiters while ignoring comments and quoted strings.
    pairs = {')': '(', ']': '[', '}': '{'}
    stack = []
    quote = None
    escaped = False
    for line_no, line in enumerate(text.splitlines(), 1):
        i = 0
        while i < len(line):
            ch = line[i]
            if quote:
                if escaped:
                    escaped = False
                elif ch == '\\':
                    escaped = True
                elif ch == quote:
                    quote = None
                i += 1
                continue
            if ch == '#':
                break
            if ch in ('"', "'"):
                quote = ch
            elif ch in '([{':
                stack.append((ch, line_no))
            elif ch in ')]}':
                if not stack or stack[-1][0] != pairs[ch]:
                    errors.append(f'Unbalanced delimiter {ch!r} at line {line_no}')
                    break
                stack.pop()
            i += 1
    if quote:
        errors.append('Unclosed quoted string at end of GDScript')
    if stack:
        errors.append(f'Unclosed delimiter {stack[-1][0]!r} from line {stack[-1][1]}')

try:
    from PIL import Image
    for name in ('hero_red.png', 'hero_blue.png', 'hero_druid.png', 'hero_guardian.png', 'hero_dark_prince.png'):
        path = ROOT / 'assets' / name
        if not path.is_file():
            errors.append(f'Missing character sprite: assets/{name}')
            continue
        with Image.open(path) as image:
            if image.mode != 'RGBA':
                errors.append(f'Unexpected character sprite format for {name}: {image.mode} {image.size}')
    for name in ('arena.png',):
        path = ROOT / 'assets' / name
        if path.is_file():
            with Image.open(path) as image:
                if image.width < 3840:
                    errors.append(f'Arena texture is not 4K width: {name} {image.size}')
    for name in ('citadel.jpg', 'forest.jpg', 'abyss.jpg'):
        path = ROOT / 'assets' / 'arenas' / name
        if not path.is_file():
            errors.append(f'Missing arena texture: assets/arenas/{name}')
            continue
        with Image.open(path) as image:
            if image.width < 3840:
                errors.append(f'Arena texture is not 4K width: {name} {image.size}')
except ImportError:
    print('NOTE: Pillow unavailable; image dimension checks skipped.')

if errors:
    print('STATIC VALIDATION FAILED:')
    for error in errors:
        print(' -', error)
    sys.exit(1)
if (ROOT / 'assets' / 'bot.png').exists():
    errors.append('Unused pixel-art placeholder assets/bot.png was not removed')
print('Static validation passed: typed signatures, resources, delimiters, ArenaDuel 1.0 features, and 4K texture assets.')
print('NOTE: Godot engine parsing, runtime behavior, controller hardware, and Windows export still require Godot 4.3+.')
