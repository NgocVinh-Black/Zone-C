#!/usr/bin/env bash
# Zone-C: dong bo man dang nhap SDDM (theme zone-frost / zone-thunder) voi theme dang dung cua shell.
# Ghi bang mau + hinh nen hien tai vao <theme>/current/ (thu muc nay thuoc user, tao luc cai dat).
# Dung: sddm_sync.sh [duong-dan-hinh-nen]
#   Khong co tham so -> giu hinh nen da dong bo truoc do, chi cap nhat mau.

# every Zone-C login theme that has a user-owned current/ (zone-frost, zone-thunder)
if [ -z "$ZONE_C_SDDM_THEME" ] && [ -z "$ZONE_C_SDDM_ONE" ]; then
    for t in /usr/share/sddm/themes/zone-frost /usr/share/sddm/themes/zone-thunder; do
        [ -d "$t/current" ] && ZONE_C_SDDM_ONE=1 ZONE_C_SDDM_THEME="$t" bash "$0" "$@"
    done
    exit 0
fi
THEME_DIR="$ZONE_C_SDDM_THEME"
CUR="$THEME_DIR/current"
SETTINGS="${XDG_CONFIG_HOME:-$HOME/.config}/zone-c/settings.json"

# Chua cai dat thu muc current/ (can sudo mot lan) -> bo qua, khong bao loi
[ -d "$CUR" ] && [ -w "$CUR" ] || exit 0
[ -f "$SETTINGS" ] || exit 0

# Zone-C assets (logo per preset), next to this script
ASSETS="$(cd "$(dirname "$0")/.." && pwd)/assets"

exec python3 - "$CUR" "$SETTINGS" "${1:-}" "$ASSETS" <<'PY'
import filecmp, json, os, shutil, subprocess, sys

cur, settings_path, wall, assets = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4]
if wall.startswith("file://"):
    wall = wall[7:]

try:
    settings = json.load(open(settings_path))
except Exception:
    settings = {}
colors = (settings.get("theme", {}) or {}).get("colors", {}) or {}
general = settings.get("general", {}) or {}

conf_path = os.path.join(cur, "theme.conf")
old = {}
if os.path.exists(conf_path):
    for line in open(conf_path):
        if "=" in line and not line.lstrip().startswith(("[", "#", ";")):
            k, v = line.split("=", 1)
            old[k.strip()] = v.strip()

conf = {}
for k in ["crust", "mantle", "base", "surface0", "surface1", "surface2", "subtext0", "subtext1",
          "text", "blue", "sapphire", "teal", "mauve", "red"]:
    v = colors.get(k)
    if isinstance(v, str) and v.startswith("#"):
        conf[k] = v
if "surface2" in conf:
    conf["edge"] = conf["surface2"]

def publish(src, name):
    """Chep src thanh current/<name> neu khac; tra ve ten file."""
    dst = os.path.join(cur, name)
    if not (os.path.exists(dst) and os.path.getsize(dst) == os.path.getsize(src)
            and int(os.path.getmtime(dst)) == int(os.path.getmtime(src))):
        tmp = dst + ".tmp"
        shutil.copy2(src, tmp)
        os.chmod(tmp, 0o644)
        os.replace(tmp, dst)
    return name

VIDEO = (".mp4", ".mkv", ".webm", ".mov")

# Hinh nen co logo ghep san ("<ten>.logo.json" canh anh, nhu man khoa FrostLockScreen.wallLogo):
# greeter dung anh "base" (khong logo) va tu bay logo 3D ra dung cho cu, giong man khoa.
LOGO_KEYS = ("logoImgW", "logoImgH", "logoCx", "logoCy", "logoW", "logoAspect", "logo")
wall_logo = None
if wall and os.path.isfile(wall) and os.path.splitext(wall)[1].lower() not in VIDEO:
    try:
        L = json.load(open(os.path.splitext(wall)[0] + ".logo.json"))
        if os.path.isfile(L.get("base", "")) and os.path.isfile(L.get("logo", "")) and L.get("imageWidth") and L.get("w"):
            wall_logo = L
    except Exception:
        wall_logo = None
if wall_logo:
    wall = wall_logo["base"]

if wall and os.path.isfile(wall):
    ext = os.path.splitext(wall)[1].lower()
    for f in os.listdir(cur):  # don file cu khac duoi
        if f.startswith(("background.", "video.")) and not f.endswith(".tmp"):
            keep = (f == "background" + ext) or (f == "video" + ext) or (ext in VIDEO and f == "background.jpg")
            if not keep:
                os.remove(os.path.join(cur, f))
    if ext in VIDEO:
        conf["video"] = publish(wall, "video" + ext)
        frame = os.path.join(cur, "background.jpg")
        if not os.path.exists(frame) or os.path.getmtime(frame) < os.path.getmtime(wall):
            subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-ss", "1", "-i", wall,
                            "-frames:v", "1", "-q:v", "3", frame], check=False)
            if os.path.exists(frame):
                os.chmod(frame, 0o644)
        conf["background"] = "background.jpg"
    else:
        conf["background"] = publish(wall, "background" + ext)
        conf["video"] = ""
else:
    for k in ("background", "video"):
        if k in old:
            conf[k] = old[k]

if wall_logo:
    conf["logo"] = publish(wall_logo["logo"], "logo.png")
    conf["logoImgW"] = str(wall_logo["imageWidth"])
    conf["logoImgH"] = str(wall_logo["imageHeight"])
    conf["logoCx"] = str(wall_logo.get("cx", 0.5))
    conf["logoCy"] = str(wall_logo.get("cy", 0.5))
    conf["logoW"] = str(wall_logo["w"])
    conf["logoAspect"] = str(wall_logo.get("logoAspect", 794 / 1626))
elif wall:
    # hinh nen moi khong co logo ghep -> bo logo cu
    if os.path.exists(os.path.join(cur, "logo.png")):
        os.remove(os.path.join(cur, "logo.png"))
else:
    for k in LOGO_KEYS:
        if k in old:
            conf[k] = old[k]

# the greeter runs as the sddm user and cannot read the home folder: hand it the avatar and the UI language
conf["lang"] = "vi" if general.get("language", "vi") == "vi" else "en"
# logical height of the main monitor, so the greeter draws at the lock screen's size (Main.qml `k`)
try:
    mons = json.loads(subprocess.run(["hyprctl", "monitors", "-j"], capture_output=True, text=True, timeout=3).stdout or "[]")
    m = next((m for m in mons if m.get("focused")), mons[0] if mons else None)
    if m and m.get("scale"):
        h = m["height"] if int(m.get("transform", 0)) % 2 == 0 else m["width"]
        conf["uiHeight"] = str(round(h / m["scale"]))
    elif "uiHeight" in old:
        conf["uiHeight"] = old["uiHeight"]
except Exception:
    if "uiHeight" in old:
        conf["uiHeight"] = old["uiHeight"]
avatar = os.path.expanduser(general.get("avatarPath") or "~/.face")
# still the default Zone-C logo: show the preset's variant, as the shell does (ZoneStyle.avatarSource)
logo = os.path.join(assets, "logo.png")
if (settings.get("theme") or {}).get("activePreset") in ("Zone Frost", "Zone ZC") and os.path.isfile(avatar) and os.path.isfile(logo) \
        and filecmp.cmp(avatar, logo, shallow=False) and os.path.isfile(os.path.join(assets, "avatar-frost.png")):
    avatar = os.path.join(assets, "avatar-frost.png")
if os.path.isfile(avatar):
    conf["avatar"] = publish(avatar, "avatar")
elif "avatar" in old:
    conf["avatar"] = old["avatar"]

if conf == old:
    sys.exit(0)

tmp = conf_path + ".tmp"
with open(tmp, "w") as f:
    f.write("# Ghi tu dong boi Zone-C (scripts/sddm_sync.sh) - dung sua tay\n[General]\n")
    for k, v in conf.items():
        f.write(f"{k}={v}\n")
os.chmod(tmp, 0o644)
os.replace(tmp, conf_path)
PY
