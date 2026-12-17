# Arena Duel 1.2 — Texture & Detail Update

## Visual assets
- Character artwork upgraded to 4K long-edge PNGs (4096 px tall, alpha preserved).
- Three 4K arena albedo maps: Citadel, Forest, and Abyss.
- Added a 4K tangent-space normal map for arena surface relief.
- Retired the unused pixel-art bot placeholder.

## Rendering
- Arena floor now uses a lit PBR material with roughness, metallic response, and normal mapping.
- Increased arena floor mesh subdivision for better surface lighting.
- Enabled directional shadows.
- Added themed perimeter dressing and lighting for each arena.

## Notes
Character art was upscaled and sharpened from the source artwork; it does not invent the same fine detail as art originally painted at 4K. The 4K files improve sampling and filtering, while source-art detail remains bounded by the original images.
Godot 4.3+ runtime/import testing is still required.
