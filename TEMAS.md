# D:\Skills — Mapa por temas

Dos formas de buscar una skill:

1. **Este archivo (`TEMAS.md`)** — mapa por *propósito*: ¿qué quieres hacer? (code, web,
   diseño, vídeo, audio, animación, contenido…). Te lleva a la carpeta/skill correcta.
2. **[`CATALOG.md`](CATALOG.md)** — índice plano de las 6347 entradas. Haz Ctrl-F por
   palabra clave y abre el `SKILL.md`/`DESIGN.md` de la ruta indicada.

Y en cualquier proyecto, di **"usa skills"** para que se elija y aplique la mejor
automáticamente (dispatcher en [`use-skills`](use-skills/)).

**Leyenda de tipo** — **Skill**: payload de skill listo para usar. **Tool+Skill**:
necesita un CLI/app/MCP externo instalado o corriendo. **Tool (enlace)**: herramienta sin `SKILL.md`; en el repo solo queda su enlace en `tools/tools.json` (instalar con `tools/install.ps1 <nombre>`). **Tool**: script local
tal cual, sin `SKILL.md` — se usa directamente (CLI, add-on, app). **Ref**: solo
referencia, nada invocable.

---

## 💻 Code & Ingeniería
Revisión, testing, arquitectura, metodología de agentes de código.

| Carpeta | Tipo | Qué | Nº |
|---|---|---|---|
| [`eng-review-skills/`](skills/eng-review-skills/) | Skill | Revisión/auditoría: BD, testing, fiabilidad (idempotency/outbox), API, frontend, concurrencia — checklist + red flags + fix | 32 |
| [`agent-skills-addyosmani/`](skills/agent-skills-addyosmani/) | Skill | Ingeniería de extremo a extremo (Addy Osmani): TDD, spec-driven, debugging, seguridad, perf, CI/CD, git workflow, shipping | 25 |
| [`caveman/`](skills/caveman/) | Skill | Metodología coding-agent: explorar, refactor seguro, migrar, revisar con evidencia, modo "caveman" | 20 |
| [`ant-design/`](skills/ant-design/) | Skill | `usage-skills/` para construir con Ant Design (v4→v5, theme tokens); `maintainer-skills/` para mantener el repo | 9 |
| [`motion-improve/`](skills/motion-improve/) | Skill | `improve`: auditoría read-only de un codebase que escribe planes priorizados para que otros agentes los ejecuten | 1 |
| [`security-audit-skill/`](skills/security-audit-skill/) | Skill | Auditoría de seguridad multi-fase con hallazgos verificados (Cloudflare, oficial) | 1 |
| [`archify/`](skills/archify/) | Tool+Skill | Diagramas de arquitectura/flujo/secuencia como HTML explorable (+ `archify-review`, solo mantenedor) | 2 |
| [`fabricjs/`](skills/fabricjs/) | Tool+Skill | Solo skill de mantenedor para abrir PRs contra fabric.js (no es "construir con Fabric") | 1 |
| [`master-skills/skills/build`](skills/master-skills/skills/build) | Skill | De idea a app/web funcionando: spec, stack mínimo, dirección de diseño, build verificado, QA en navegador, deploy | — |

También en **awesome-claude-skills** (ver Automatización): `security-review`, `testing` (Playwright), `skill-creator`, `mcp-builder`.

---

## 🌐 Web & Frontend
Landing pages, portfolios, sitios, prototipos HTML, componentes.

| Carpeta | Tipo | Qué | Nº |
|---|---|---|---|
| [`taste-skill/`](skills/taste-skill/) | Skill | Frontend/diseño anti-slop: landing, portfolios, rediseños, calidad Awwwards. `taste-skill/` = kit v2.5.1 con gate de cierre | 13 |
| [`uizze-skills/`](skills/uizze-skills/) | Skill | Anti UI slop: contrato de diseño + gate de cierre, `image-to-ui` (screenshot → UI 1:1), radar de referencias (MCP de pago opcional) | 5 |
| [`jakubkrehel-skills/`](skills/jakubkrehel-skills/) | Skill | `better-ui` y familia: layout, tipografía, color, motion, accesibilidad, copy; interface-review, variantes | 16 |
| [`refero-design/`](skills/refero-design/) | Skill | Diseñar desde referencias de productos reales (investigar → dirección → construir) | 1 |
| [`superfuture-design-review/`](skills/superfuture-design-review/) | Skill | Crítica de diseño priorizada (URL/screenshot/componente) con fixes; sin LICENSE upstream | 1 |
| [`libraries-dev/`](skills/libraries-dev/) | Skill | Instala efectos UI para interfaces de IA (9 librerías + 3 modelos) donde encajan | 1 |
| [`mengto-skills/`](skills/mengto-skills/) | Skill | Meng To: 102 de web-design (`beautiful-shadows`, glass, shaders…), 3D, juegos, ilustración, video | 226 |
| [`thinkui-skills/`](skills/thinkui-skills/) | Skill | `thinkui-anti-slop`: 6 chequeos antes de dar una UI por terminada; `thinkui` necesita su MCP de pago | 2 |
| [`vercel-agent-skills/`](skills/vercel-agent-skills/) | Skill | Vercel oficial: `web-design-guidelines` (revisar UI), `writing-guidelines`, React/Next best practices, view transitions, deploy | 9 |
| [`impeccable/`](skills/impeccable/) | Skill | Revisor/constructor de craft de UI a nivel de código | 1 |
| [`html-anything-skills/`](skills/html-anything-skills/) | Skill | Plantillas de entregable HTML autocontenido: artículos, cards, prototipos, reportes, résumés | 81 |
| [`huashu-design/`](skills/huashu-design/) | Skill | 花叔Design: prototipos HTML, slides, GSAP, export MP4/GIF, review | 1 |
| [`ant-design/`](skills/ant-design/) | Skill | Construir UIs con Ant Design (ver Code) | 9 |
| [`shadcn-skills/`](skills/shadcn-skills/) | Skill | shadcn/ui oficial: añadir/arreglar/estilizar componentes, registries, presets, migrar Radix→Base | 2 |
| [`magic-ui/`](skills/magic-ui/) | Skill | Magic UI oficial: componentes React animados (bordes, marquees, efectos) vía registry de shadcn | 1 |
| [`storybook-skills/`](skills/storybook-skills/) | Skill | Storybook oficial: instalar, escribir y testear stories (con a11y), ui-review visual, docs de componentes | 7 |
| [`playwright-skills/`](skills/playwright-skills/) | Tool+Skill | Playwright oficial: automatizar navegador/tests (`playwright-cli`), component testing, leer traces | 3 |

Stack UI del tweet "17 repos" (Penpot, Radix, Tailwind, Lucide, Motion, Floating UI, cmdk, Sonner, Embla, dnd kit, Recharts, axe-core…): son librerías, no skills → links en `tools/tools.json`, categoría `ui-stack`.

| Carpeta | Tipo | Qué | Nº |
|---|---|---|---|
| [`open-design-skills/design-templates/`](skills/open-design-skills/design-templates/) | Skill | Plantillas HTML completas: dashboards, pitch books, artefactos | 113 |

Para la **estética/estilo** del sitio, ve a 🎨 Diseño.

---

## 🎨 Diseño (sistemas, UI, branding)
Direcciones visuales, design systems con tokens, UI kits.

| Carpeta | Tipo | Qué | Nº |
|---|---|---|---|
| [`open-design-skills/design-systems/`](skills/open-design-skills/design-systems/) | Skill | 152 sistemas: cada uno DESIGN.md + tokens.css + design-tokens.json + tailwind-v4.css. Elige por marca/estética | 152 |
| [`open-design-skills/skills/`](skills/open-design-skills/skills/) | Skill | Superset más amplio: direcciones de diseño, extracción, crítica, gen. de imagen/audio | 162 |
| [`awesome-design-skills/`](skills/awesome-design-skills/) | Skill | Sistemas de estilo (SKILL.md + DESIGN.md). Elige por estética | 68 |
| [`ui-ux-pro-max/`](skills/ui-ux-pro-max/) | Skill | Inteligencia de diseño consultable + branding + styling + slides | 7 |

> **Solapamiento**: `taste-skill`, `awesome-design-skills` y varias de `open-design-skills/skills` comparten linaje. `open-design-skills` es el superset más amplio — empieza ahí.

---

## 🧭 UX (research & proceso)
Heurísticas, personas, journey maps, estrategia, crítica. Conocimiento (no genera archivos).

| Carpeta | Tipo | Qué | Nº |
|---|---|---|---|
| [`designer-skills/`](skills/designer-skills/) | Skill | Proceso UX: research, sistemas, ops, interacción, estrategia, crítica — ver `INDEX.md` | 107 |
| [`awesome-ux-skills/`](skills/awesome-ux-skills/) | Skill | Heurísticas, personas, journey/storyboard, double-diamond, accesibilidad, Dieter Rams | 23 |

---

## 🎬 Vídeo (edición & producción)
Editar footage real, reels verticales, motion graphics programático con Remotion.

| Carpeta / skill | Tipo | Qué | Nº |
|---|---|---|---|
| [`video-use/`](skills/video-use/) | Skill | Edita cualquier vídeo por conversación: transcribe, corta, color grade, overlays, subtítulos (+ manim-video) | 2 |
| [`ecc-affaan-skills/skills/video-editing`](skills/ecc-affaan-skills/skills/video-editing) | Skill | Pipeline footage real: FFmpeg→Remotion→ElevenLabs→fal.ai→Descript/CapCut | — |
| [`ecc-video-editing/`](skills/ecc-video-editing/) | Skill | Pipeline de edición AI para footage real (mit-network/everything-claude-code) | 1 |
| [`vertical-video-editing-skills/`](skills/vertical-video-editing-skills/) | Skill | Script + talking-head/voiceover → short 9:16 vía HyperFrames | 1 |
| [`video-editor-plugin/`](skills/video-editor-plugin/) | Skill | Edición general: trim/compress/merge/resize/captions/title cards/GIFs/watermarks | 1 |
| [`video-production-skills/`](skills/video-production-skills/) | Skill | HyperFrames/Remotion: dirección de motion, openers, estilo SaaS oscuro, QC de réplica | 4 |
| [`claude-remotion-skill/`](skills/claude-remotion-skill/) | Skill | Remotion (React→MP4): intros/outros/logos/reels/promos, animación de texto | 1 |
| [`ecc-affaan-skills/skills/remotion-video-creation`](skills/ecc-affaan-skills/skills/remotion-video-creation) | Skill | 29 reglas Remotion: 3D, animaciones, audio, captions, charts, transiciones | — |
| [`video-motion-craft/`](skills/video-motion-craft/) | Skill | Remotion + FFmpeg/Whisper (trim, jump-cut, captions, overlays) | 1 |
| [`remotion-ffmpeg-video-skill/`](skills/remotion-ffmpeg-video-skill/) | Skill | Remotion + FFmpeg | 1 |
| [`master-skills/skills/edit`](skills/master-skills/skills/edit) | Skill | Corta dead space, añade captions y visuales dinámicos, stop-motion | — |
| [`pixel2motion/`](skills/pixel2motion/) | Skill | Imágenes/pixel-art → motion/vídeo | 1 |
| [`brag/`](skills/brag/) | Skill | Código de un proyecto → vídeo de lanzamiento vía Hyperframes | 1 |
| [`jianshuo-claude-skills/`](skills/jianshuo-claude-skills/) | Skill | Producción de vídeo (王建硕): subtítulos, dubbing, reframe, multicam, overlay, segmentación, texto→vídeo, localización | ~15 |

> Remotion, FFmpeg y Whisper son **herramientas upstream** (framework React de vídeo, transcodificador, ASR) que estas skills usan como dependencias; no están como carpetas aquí.

---

## 🔊 Audio & Voz
Clonado de voz, dubbing, transcripción, TTS, generación de audio.

| Carpeta / skill | Tipo | Qué | Nº |
|---|---|---|---|
| [`tts-voice-bank/`](skills/tts-voice-bank/) | Tool | Banco de voces TTS rápidas: `voz.py` (edge-tts, 19 presets: narrador YouTube, tiktok, loquendo, robot, ardilla, acentos) + guía TikTok TTS / Loquendo / Zueira / webs gratis / Piper-Kokoro offline | 1 |
| [`lyric-swap-lipsync/`](skills/lyric-swap-lipsync/) | Skill | **Cambiar lo que dice o canta un personaje** (estilo TikTok) con la misma voz y ritmo + lip-sync: UVR/Demucs → ViiTorVoice-NAR/AuK (habla) o SoulX-Singer/YingMusic/ACE-Step (canto) o Seed-VC/RVC → LatentSync/MuseTalk. Herramientas en [`tools/`](tools/README.md) | 1 |
| [`VoiceStudio/`](skills/VoiceStudio/) | Tool+Skill | App local tipo ElevenLabs: clonar voz, dubbing, transcripción — necesita VoiceStudio corriendo | 2 |
| [`ecc-affaan-skills/skills/fal-ai-media`](skills/ecc-affaan-skills/skills/fal-ai-media) | Skill | Gen. de imagen/vídeo/**audio** (TTS CSM-1B, video→audio ThinkSound) vía fal.ai MCP | — |
| `jianshuo-claude-skills/` dubbing/transcribing/voicedrop | Tool+Skill | [`wjs-dubbing-video`](skills/jianshuo-claude-skills/wjs-dubbing-video), [`wjs-transcribing-audio`](skills/jianshuo-claude-skills/wjs-transcribing-audio), [`wjs-translating-subtitles`](skills/jianshuo-claude-skills/wjs-translating-subtitles), [`wjs-voicedrop`](skills/jianshuo-claude-skills/wjs-voicedrop) (necesita MCP voicedrop.cn) | — |

---

## 🎞️ Animación & Motion graphics
Principios, tipografía cinética, Lottie, Motion.dev, GSAP, animación web/UI.

| Carpeta | Tipo | Qué | Nº |
|---|---|---|---|
| [`animation-principles/`](skills/animation-principles/) | Skill | Los 12 principios de Disney, indexados 12 formas (dominio, rol, elemento UI, tool, timing, emoción…) | 144 |
| [`motion-skills/`](skills/motion-skills/) | Skill | 15 packs: TikTok, explainers, data charts, web/GSAP, WebGL/3D, Manim, ecommerce, ads, tipografía cinética | 51 |
| [`emilkowalski-skills/`](skills/emilkowalski-skills/) | Skill | Craft de animación/UI (Vercel, Sonner/Vaul, animations.dev) — `emil-design-eng`, `ask-emil` elige la skill | 20 |
| [`motion-design-skill/`](skills/motion-design-skill/) | Skill | Animación consciente de Lottie/dotLottie (LottieFiles) | 1 |
| [`motion-dev-animations-skill/`](skills/motion-dev-animations-skill/) | Skill | Motion.dev (sucesor de Framer Motion): React/Next/Svelte/Astro, 120fps GPU | 1 |

---

## 🎮 Juegos: Roblox
Pelea, animación, efectos, físicas, sonido, sangre, NPC, partidas, modelos 3D, UI y miniaturas en Roblox Studio.

| Carpeta | Tipo | Qué | Nº |
|---|---|---|---|
| [`roblox-get-started/`](skills/roblox-get-started/) | Tool+Skill | **Empieza aquí**: skill oficial de Roblox que conecta Studio con Claude (MCP) | 1 |
| [`rodesigner-roblox-skills/`](skills/rodesigner-roblox-skills/) | Skill | Combate, game feel, efectos, movimiento, audio, cinemáticas, partidas y lobbies, NPC, UI móvil, flujo de trabajo completo, errores comunes, arte de tienda | 13 |
| [`studio-kits-roblox-skills/`](skills/studio-kits-roblox-skills/) | Skill | Con scripts listos: ragdoll, golpes, animaciones, sonidos, rondas, vista/oído de NPC, colocar objetos, vehículos con ruta, loot, y pruebas (play test, fuzz de remotes, fugas de memoria) | 12 |
| [`xyzin-r6-animation/`](skills/xyzin-r6-animation/) | Skill | Animación R6: combos M1, patadas, dashes, slams, armas | 1 |
| [`animate-roblox-characters/`](skills/animate-roblox-characters/) | Tool+Skill | Animar personajes en Blender (necesita Blender MCP) | 1 |
| [`roblox-game-feel/`](skills/roblox-game-feel/) | Skill | Sensación de impacto: golpes, cámara, sonido | 1 |
| [`roblox-blood-fx/`](skills/roblox-blood-fx/) | Skill (propia) | Sangre estilizada: ráfagas, manchas que se borran, opción de apagarla, límites y etiquetas de madurez | 1 |
| [`roblox-vfxmith/`](skills/roblox-vfxmith/) | Tool+Skill | VFX: crear, buscar entre 1.927 efectos reales, copiar una referencia y revisar packs descargados (backdoors) | 6 |
| [`roblox-vfx-animation/`](skills/roblox-vfx-animation/) | Skill | VFX sincronizados con animación R6/R15: slashes, impactos, hitstop, flipbooks | 1 |
| [`roblox-vfx-v2/`](skills/roblox-vfx-v2/) | Tool+Skill | VFX estilo anime en un simulador de navegador, luego se exporta a Studio | 1 |
| [`roblox-moon-animator/`](skills/roblox-moon-animator/) | Skill | Animar con Moon Animator 2: plan, exportar e integrar en el juego | 1 |
| [`roblox-r15-animator/`](skills/roblox-r15-animator/) | Tool+Skill | Golpes, patadas y esquivas R15 en Blender, con vista previa para aprobar | 1 |
| [`roblox-animation-critic/`](skills/roblox-animation-critic/) | Skill | Revisa animaciones frame a frame y corrige poses rígidas y tiempos | 1 |
| [`flowrpot-roblox-skills/`](skills/flowrpot-roblox-skills/) | Tool+Skill | Criaturas y props por piezas: modelar, animar y hacer cinemáticas | 3 |
| [`roblox-ui-craft-review/`](skills/roblox-ui-craft-review/) | Skill | UI que no parece hecha por IA, y una revisión crítica de la UI | 2 |
| [`roblox-gui-reference/`](skills/roblox-gui-reference/) | Skill | Copiar una referencia de UI con precisión y comprobarla en varios dispositivos | 1 |
| [`roblox-ui-scaled/`](skills/roblox-ui-scaled/) | Skill | UI ordenada que escala bien en móvil, tablet, PC y consola | 1 |
| [`figma-to-roblox-ui/`](skills/figma-to-roblox-ui/) | Skill | Pasar diseños de Figma a la UI de Studio | 1 |
| [`voxel-skills/`](skills/voxel-skills/) | Skill | Criaturas, armas y objetos de cubos con studs, con animación, efectos y sonido | 6 |
| [`el4cteo-roblox-skills/`](skills/el4cteo-roblox-skills/) | Skill | Controles, chat, teletransporte y matchmaking, analíticas, Open Cloud, pruebas y revisión de código | 7 |
| [`reliasdomi-roblox-agent-skills/`](skills/reliasdomi-roblox-agent-skills/) | Skill | Simular la economía, primer minuto del jugador, estudio de mercado, pruebas sin Studio y en móvil | 5 |
| [`ashexplained-roblox-skills/`](skills/ashexplained-roblox-skills/) | Skill | Revisar la seguridad de modelos de la Creator Store y cumplir las políticas de Roblox | 2 |
| [`roblox-blender-creature/`](skills/roblox-blender-creature/) | Tool+Skill | Imagen → modelo 3D listo para Roblox (Blender MCP + Hunyuan3D-2) | 1 |
| [`roblox-kitbash/`](skills/roblox-kitbash/) | Skill | Armas, torretas, vehículos y props por piezas, sin aspecto de cajas | 1 |
| [`stud-ui-clean-roblox/`](skills/stud-ui-clean-roblox/) | Skill | UI estilo simulador con studs: tienda, HUD, rebirth, recompensas | 1 |
| [`roblox-thumbnails/`](skills/roblox-thumbnails/) | Skill | Miniaturas e iconos según los juegos top (API Intelfy; Gemini para generar) | 1 |
| [`roblox-gfx/`](skills/roblox-gfx/) | Tool+Skill | Renders GFX de avatares en Blender | 1 |
| [`roblox-game-score/`](skills/roblox-game-score/) | Tool+Skill | Banda sonora propia en loops (necesita ACE-Step) | 1 |
| [`scenario-skills/`](skills/scenario-skills/skills/game-engines/roblox/) | Skill | 14 `scenario-roblox-*`: gameplay, animación, VFX/audio, UI, datos, redes, rendimiento… | 14 |
| [`awesome-gamedev-agent-skills/`](skills/awesome-gamedev-agent-skills/) | Skill | `roblox-physics`, `roblox-characters`, `roblox-networking`, `roblox-luau` y más | 8 |

---

## 🧍 Personajes 2D (rigging & animación)
De arte/PSD a personaje animable; sprites de juego; After Effects.

| Carpeta | Tipo | Qué | Nº |
|---|---|---|---|
| [`live2d-from-art/`](skills/live2d-from-art/) | Skill | Live2D interactivo desde arte o PNG/PSD por capas — cutout, inpaint, mesh+param, MOC3 | 1 |
| [`live2d-agent-kit/`](skills/live2d-agent-kit/) | Skill | Live2D vía psd2live, super-res, validación Cubism real, empaquetado VTube Studio | 1 |
| [`PuppetLoom/`](skills/PuppetLoom/) | Tool+Skill | Personajes 2D animables desde PSD por capas vía CLI PuppetLoom | 1 |
| [`spine-animation-ai/`](skills/spine-animation-ai/) | Skill | Animación esquelética Spine 2D dirigida por IA | 1 |
| [`svg-character-animator/`](skills/svg-character-animator/) | Skill | Máquina de estados de personaje/mascota SVG — morph poses/emociones, idle, export iOS/SwiftUI | 1 |
| [`character-animation-skill/`](skills/character-animation-skill/) | Skill | Animación de personaje | 1 |
| [`img2game2d/`](skills/img2game2d/) | Skill | Concept art → assets 2D de juego: sprite sheets, rigs, atlases, export Godot/Unity/Spine/Phaser/PixiJS | 1 |
| [`MotionLoom/`](skills/MotionLoom/) | Tool+Skill | Producción de animación project-aware con evidencia de runtime y handoff review-first | 1 |
| [`ae-agent-skills/`](skills/ae-agent-skills/) | Tool+Skill | Edición After Effects vía `ae-cli`: escenas JSON declarativas + edición comando a comando | 2 |

---

## 🖼️ Imagen & Arte / Assets
Generación y manipulación de imagen, PSD por capas.

| Carpeta / skill | Tipo | Qué | Nº |
|---|---|---|---|
| [`gpt-image2-layered-psd/`](skills/gpt-image2-layered-psd/) | Skill | Divide una imagen en PNGs de elementos semánticos + ensambla un PSD editable por capas | 1 |
| [`img2game2d/`](skills/img2game2d/) | Skill | Concept art → assets de juego (ver Personajes 2D) | 1 |
| [`ecc-affaan-skills/skills/fal-ai-media`](skills/ecc-affaan-skills/skills/fal-ai-media) | Skill | Text-to-image (Nano Banana), image→video (Seedance/Kling/Veo 3) vía fal.ai | — |

También en **awesome-claude-skills**: mejora de imagen, canvas art, generación de temas.

---

## 👤 Visión facial (detección & análisis)
Detección de caras, landmarks, parsing/segmentación, atributos, reconocimiento e inferencia.

| Carpeta | Tipo | Qué | Nº |
|---|---|---|---|
| [`face-analysis-skill/`](skills/face-analysis-skill/) | Skill (autorada) | Guía de pipeline (detección → landmarks → parsing/segmentación → preprocesado → inferencia) y qué librería usar cuándo: InsightFace, MediaPipe, RetinaFace, OpenCV, YOLO, DeepFace, dlib, face-alignment, SAM2, ONNX Runtime, OpenVINO, TensorRT… Incluye notas de licencia y privacidad. Las librerías no se clonan: dice cuál instalar y cómo combinarlas | 1 |

---

## ✂️ Papercraft, troquelado & fabricación
Figuras armables, plantillas de corte, encajes simétricos, dielines de empaques, CAD paramétrico.

| Carpeta | Tipo | Qué | Nº |
|---|---|---|---|
| [`Export-Paper-Model-from-Blender/`](tools/README.md#export-paper-model-from-blender) | Tool (enlace) | Add-on de Blender: despliega un modelo 3D en piezas planas con pestañas de pegado, numeración de bordes y pliegues valle/montaña → SVG/PDF. Requiere Blender ≥5.0; manejable vía Blender MCP | — |
| [`boxes/`](tools/README.md#boxes) | Tool (enlace) | Boxes.py: 100+ generadores de cajas para corte láser con finger joints, ranura-lengüeta, living hinges y compensación de kerf → SVG (CLI Python) | — |
| [`openscad-skills/`](skills/openscad-skills/) | Skill | OpenSCAD + BOSL2: planificar modelos paramétricos, organizers de juegos de mesa; `projection()` → SVG/DXF para cortar | 4 |
| [`cadquery-skills/`](skills/cadquery-skills/) | Skill | CadQuery: planificar, generar código, ensamblajes con restricciones, exportar (STL/STEP/SVG/DXF), versionar diseños | 5 |
| [`packbox/`](tools/README.md#packbox) | Tool (enlace) | PackBox Studio: dielines de empaques + editor de arte + preview 3D del plegado (Electron, requiere Node) | — |
| [`packaging-dieline-generator/`](tools/README.md#packaging-dieline-generator) | Tool (enlace) | Dielines de cajas a partir de medidas y grosor de cartón → SVG 1:1 mm / PDF; un solo HTML en `release/` | — |

Para papercraft de figuras: modelo en Blender (o `open-design-skills/skills/fal-3d`) →
`Export-Paper-Model` → PDF con las skills de pdf. Para encajes exactos: `boxes/` u OpenSCAD.

---

## 🧱 Texturas HD, PBR & materiales
Texturas seamless/tileables, mapas PBR (albedo, normal, height, roughness, metallic, AO), réplica de materiales desde foto, upscale.

| Carpeta | Tipo | Qué | Nº |
|---|---|---|---|
| [`loom/`](skills/loom/) | Skill | **Primera opción, local y gratis.** Texturas seamless por construcción escritas como código JS (ladrillo, piedra, madera, metal, óxido, lava, sci-fi…) → todos los mapas PBR + preview iluminada, aviso de costuras, visor en vivo. Requiere Node ≥22.18 y `npm install` | 1 |
| [`Materialize/`](tools/README.md#materialize) | Tool (enlace) | **Réplica desde foto**: foto de una superficie → height, normal, metallic, smoothness, AO. Proyecto Unity; usar el build de Windows de Releases | — |
| [`scenario-skills/`](skills/scenario-skills/) | Tool+Skill | `scenario-textures` (tileables desde texto o referencia, packs temáticos, upscale 2×–8× sin romper el tile), `scenario-patina-retexture` (PBR sobre una malla), `dcc/blender/scenario-blender-texturing-shading` y `-uv-baking`, `game-engines/unreal/scenario-unreal-materials`. Necesita el MCP de Scenario (de pago) | 167 |
| [`shader-skills/`](skills/shader-skills/) | Skill | Texturas procedurales en GLSL (ruido, terreno, agua, nubes): resolución ilimitada, para web/juegos | 1 |

Flujo típico: genera o replica la base (`loom`, Materialize, `fal-generate`/`fal-image-edit`) →
upscale (`fal-upscale`, `scenario-textures`) → aplicar/hornear en Blender vía Blender MCP.

---

## ✍️ Contenido & Social
Short-form viral, hooks/captions, publicación, crecimiento, X/Twitter, YouTube.

| Carpeta | Tipo | Qué | Nº |
|---|---|---|---|
| [`social-media-skills/`](skills/social-media-skills/) | Skill | Operación de redes: contenido, analítica, campañas, comunidad, herramientas (canva, capcut), audiencia | 106 |
| [`content-skills/`](skills/content-skills/) | Skill | Contenido viral corto: hooks, captions/CTAs, formatos por plataforma (TikTok, Reels, Shorts) | 7 |
| [`master-skills/skills/virality`](skills/master-skills/skills/virality) | Skill | Encuentra lo que funciona (LinkedIn+YouTube) y lo reescribe en tu voz → guion short-form | — |
| [`jianshuo-claude-skills/`](skills/jianshuo-claude-skills/) | Skill/Tool+Skill | Publicación (Hugo, WeChat, 小红书, X, App Store, TestFlight), minería/reescritura de artículos, crecimiento en X | ~20 |

---

## 📣 Ads & Marketing
Publicidad paga multi-plataforma.

| Carpeta | Tipo | Qué | Nº |
|---|---|---|---|
| [`claude-ads/`](skills/claude-ads/) | Skill | 12 plataformas (Google/Meta/YouTube/LinkedIn/TikTok/Microsoft/Apple/Amazon/Reddit/Pinterest/Snapchat/X): auditoría, presupuesto, creatividad, atribución. `ads/` es el conductor raíz | 34 |

---

## 📄 Docs & Slides
Documentos, presentaciones, decks.

| Carpeta | Tipo | Qué | Nº |
|---|---|---|---|
| [`awesome-claude-skills/document-skills/`](skills/awesome-claude-skills/document-skills/) | Skill | Los estándar docx / pdf / pptx / xlsx | 4 |
| [`html-ppt-skill/`](skills/html-ppt-skill/) | Skill | HTML PPT Studio: 36 temas, decks, layouts, animaciones | 1 |
| [`open-design-skills/design-templates/`](skills/open-design-skills/design-templates/) | Skill | Decks y pitch books HTML (ver Web) | 113 |

---

## 🔌 Automatización (MCP / conectores externos)
Requieren un servidor MCP o CLI externo conectado.

| Carpeta | Tipo | Qué | Nº |
|---|---|---|---|
| [`awesome-claude-skills/composio-skills/`](skills/awesome-claude-skills/composio-skills/) | Tool+Skill | 832 stubs `<app>-automation` (Slack, Notion, Gmail, Adobe, Ahrefs…) — **necesitan el MCP Rube conectado** | 832 |
| [`awesome-claude-skills/`](skills/awesome-claude-skills/) (top-level) | Skill | 28 generalistas: artifacts, branding, changelog, escritura, growth, dominios, facturas, resumes, Twitter, YouTube, testing Playwright, crear skills/MCP | 28 |
| [`Agent-Reach/`](skills/Agent-Reach/) | Tool+Skill | Lee/busca Twitter/Reddit/YouTube/GitHub/Bilibili/XHS sin API keys — **necesita el CLI agent-reach** | 1 |

---

## 📚 Referencia (no son skills)
No invocable; material de consulta o índices que enlazan fuera.

| Carpeta | Qué |
|---|---|
| [`reference-docs/`](skills/reference-docs/) | Fuentes autoritativas (OWASP, Google eng-practices, system-design-primer, clean-code-js, redis-doc) — base de `eng-review-skills` |
| [`awesome-claude-design/`](skills/awesome-claude-design/) | Índice curado de archivos `DESIGN.md` (VoltAgent) — enlaza fuera |
| [`behisecc-awesome-claude-skills/`](skills/behisecc-awesome-claude-skills/) | Awesome-list de Claude Skills por categoría (BehiSecc) — enlaza fuera |
| [`claude-code-video-toolkit/`](skills/claude-code-video-toolkit/) | README que apunta a herramientas de producción de vídeo |
| [`claude-quickstarts/`](skills/claude-quickstarts/) | Apps de ejemplo de Anthropic |

---

_Para el índice completo, buscable línea por línea, ve a [`CATALOG.md`](CATALOG.md). Al
añadir repos nuevos: regenera el catálogo (`python .catalog/build_catalog.py`) y actualiza
este mapa y la tabla del [`README.md`](README.md)._
