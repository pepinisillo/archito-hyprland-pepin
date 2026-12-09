-- NVIDIA (solo PC de escritorio; desactivado en la laptop Intel)
-- hl.env("LIBVA_DRIVER_NAME", "nvidia")
-- hl.env("GBM_BACKEND", "nvidia-drm")
-- hl.env("__GLX_VENDOR_LIBRARY_NAME", "nvidia")
-- hl.env("WLR_NO_HARDWARE_CURSORS", "1")
-- hl.env("NVD_BACKEND", "direct")
-- hl.env("__GL_SYNC_TO_VBLANK", "0")
-- hl.env("__GL_GSYNC_ALLOWED", "0")
-- hl.env("__GL_VRR_ALLOWED", "0")

hl.env("XDG_SESSION_TYPE", "wayland")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "x11")

-- Cursor
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")

-- Fix Dolphin
hl.env("XDG_MENU_PREFIX", "arch-")

-- qt6ct
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")

-- FRANK MANGA+: límite de caché de imágenes (MB)
hl.env("MANGAPLUS_IMAGE_CACHE_MAX_MB", "51200")
