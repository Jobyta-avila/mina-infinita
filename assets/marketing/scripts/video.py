import bpy, json
M = "C:/Users/mirey/OneDrive/Documentos/Obsidian Vault/Juego de minería/juego/assets/marketing/"
FONT = "C:/Users/mirey/AppData/Local/Roblox/Versions/version-9861e0afdbf343b9/content/fonts/LuckiestGuy-Regular.ttf"
FPS = 30
sc = bpy.context.scene
sc.render.fps = FPS
sc.render.resolution_x, sc.render.resolution_y = 1280, 720
sc.render.resolution_percentage = 100
sc.view_settings.view_transform = "Standard"
ed = sc.sequence_editor_create()
strips = ed.strips
font = bpy.data.fonts.load(FONT)
log = {}

SEG = [  # archivo, desde (s), duración (s), texto
    ("raw/clips/1_spawn.mp4", 0.3, 5.0, "¡MINA Y HAZTE RICO!"),
    ("raw/clips/2_minar.mp4", 0.5, 5.5, "PICA BLOQUES"),
    ("raw/clips/3_vender.mp4", 0.0, 4.6, "VENDE TUS MINERALES"),
    ("raw/clips/6_volcan.mp4", 0.0, 6.5, "¡10 POZOS INFINITOS!"),
    ("raw/clips/5_museo.mp4", 3.5, 3.2, "¡COMPLETA EL MUSEO!"),
]

def trim(s, start, off, length):
    s.frame_start = start - off
    s.frame_offset_start = off
    s.frame_offset_end = max(0, s.frame_duration - off - length)

t = 1
for path, frm, dur, label in SEG:
    off, length = int(frm * FPS), int(dur * FPS)
    mv = strips.new_movie("v", M + path, 2, 1, fit_method="FILL")
    trim(mv, t, off, length)
    mv.channel = 2
    try:
        sd = strips.new_sound("a", M + path, 1, 1)
        trim(sd, t, off, length)
        sd.channel = 1
        sd.volume = 0.7
    except Exception as e:
        log["sound"] = str(e)
    tx = strips.new_effect("t", "TEXT", 6, t, length=length)
    tx.text = label
    tx.font = font
    tx.font_size = 78
    tx.color = (1.0, 0.85, 0.25, 1)
    tx.use_outline = True
    tx.outline_color = (0.27, 0.12, 0.04, 1)
    tx.outline_width = 0.12
    tx.use_shadow = True
    tx.shadow_color = (0, 0, 0, 0.7)
    tx.location = (0.5, 0.1)
    tx.alignment_x = "CENTER"
    log[label] = (mv.frame_final_start, mv.frame_final_end, mv.frame_duration)
    t += length

img = strips.new_image("fin", M + "raw/final.png", 2, t, fit_method="FILL")
img.frame_final_duration = int(3.5 * FPS)
end = t + int(3.5 * FPS)
sc.frame_start, sc.frame_end = 1, end - 1
# fundido de entrada y salida
for s, a, b in [(None, 0, 0)]:
    pass
sc.render.image_settings.media_type = "VIDEO" if hasattr(sc.render.image_settings, "media_type") else None
sc.render.image_settings.file_format = "FFMPEG"
ff = sc.render.ffmpeg
ff.format = "MPEG4"
ff.codec = "H264"
ff.constant_rate_factor = "HIGH"
ff.ffmpeg_preset = "GOOD"
ff.audio_codec = "AAC"
ff.audio_bitrate = 192
sc.render.filepath = M + "Video.mp4"
sc.render.use_sequencer = True
log["end"] = end
print("JSONOUT" + json.dumps(log))
print("STRIPS", [(s.type, s.channel, s.frame_final_start) for s in strips])
bpy.ops.render.render(animation=True)
