# Opzioni di compilazione del motore Godot alleggerito per Android (template di esportazione su misura).
# Stessi moduli spenti del web (tools/template/custom.py), con le differenze di Android:
# - i thread restano (Android li usa sempre);
# - niente Vulkan: dalla 0.15.1 il gioco su Android usa solo il renderer Compatibility (OpenGL ES 3),
#   più veloce sul telefono di Lorenzo. Se un giorno si torna a Vulkan, vulkan = True e module_glslang_enabled = True.
# Piattaforma, target e architettura li passa tools/template_android/compila_android.sh; la CI lo usa nel job
# "template-android" di build-web.yml. Sta in una cartella sua: cambiarlo non ricompila il template web.
production = True
optimize = "size"
lto = "full"
deprecated = False
minizip = False
brotli = True            # serve al carattere predefinito del motore (WOFF2): senza, i testi senza font proprio diventano quadratini
vulkan = False
opengl3 = True
# La fisica 2D resta: TouchScreenButton (joystick e pulsanti) usa le forme 2D.
# La navigazione 2D resta: i nemici trovano la strada con NavigationServer2D (scripts/enemies).
disable_navigation_3d = True
disable_xr = True

# Moduli spenti (il gioco usa: gdscript, freetype, text_server_fb, noise, ogg/vorbis, svg, webp,
# godot_physics_3d, gltf, regex non serve).
module_text_server_adv_enabled = False
module_text_server_fb_enabled = True
module_csg_enabled = False
module_gridmap_enabled = False
module_navigation_3d_enabled = False
module_openxr_enabled = False
module_webxr_enabled = False
module_mobile_vr_enabled = False
module_theora_enabled = False
module_mp3_enabled = False
module_enet_enabled = False
module_upnp_enabled = False
module_webrtc_enabled = False
module_websocket_enabled = False
module_multiplayer_enabled = False
module_jsonrpc_enabled = False
module_lightmapper_rd_enabled = False
module_xatlas_unwrap_enabled = False
module_vhacd_enabled = False
module_meshoptimizer_enabled = False
module_fbx_enabled = False
module_jolt_physics_enabled = False
module_raycast_enabled = False
module_objectdb_profiler_enabled = False
module_camera_enabled = False
module_regex_enabled = False
module_visual_shader_enabled = False
module_zip_enabled = False
module_msdfgen_enabled = False
module_tinyexr_enabled = False
module_hdr_enabled = False
module_dds_enabled = False
module_ktx_enabled = False
module_tga_enabled = False
module_bmp_enabled = False
module_jpg_enabled = False
module_basis_universal_enabled = False
module_astcenc_enabled = False
module_etcpak_enabled = False
module_betsy_enabled = False
module_cvtt_enabled = False
module_bcdec_enabled = False
module_glslang_enabled = False
