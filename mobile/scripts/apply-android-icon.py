from pathlib import Path

root = Path("mobile/android/app/src/main/res")
(root / "drawable").mkdir(parents=True, exist_ok=True)
(root / "mipmap-anydpi").mkdir(parents=True, exist_ok=True)
(root / "mipmap-anydpi-v26").mkdir(parents=True, exist_ok=True)

white = "M198,116 L58,255 L197,394 L336,256 L299,219 L269,249 L274,256 L197,332 L120,256 L197,178 L212,191 L242,161 Z"
gray = "M314,115 L174,255 L211,292 L242,262 L237,255 L315,179 L390,256 L315,331 L300,318 L268,349 L314,395 L454,255 Z"

foreground = f"""<?xml version="1.0" encoding="utf-8"?>
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="108dp" android:height="108dp"
    android:viewportWidth="512" android:viewportHeight="512">
    <group android:scaleX="0.80" android:scaleY="0.80"
        android:pivotX="256" android:pivotY="256">
        <path android:fillColor="#E7E8EB" android:pathData="{white}"/>
        <path android:fillColor="#858A94" android:pathData="{gray}"/>
    </group>
</vector>
"""

legacy = f"""<?xml version="1.0" encoding="utf-8"?>
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="108dp" android:height="108dp"
    android:viewportWidth="512" android:viewportHeight="512">
    <path android:fillColor="#000000" android:pathData="M0,0 H512 V512 H0 Z"/>
    <group android:scaleX="0.80" android:scaleY="0.80"
        android:pivotX="256" android:pivotY="256">
        <path android:fillColor="#E7E8EB" android:pathData="{white}"/>
        <path android:fillColor="#858A94" android:pathData="{gray}"/>
    </group>
</vector>
"""

adaptive = """<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@android:color/black"/>
    <foreground android:drawable="@drawable/ic_launcher_foreground"/>
</adaptive-icon>
"""

(root / "drawable" / "ic_launcher_foreground.xml").write_text(foreground, encoding="utf-8")
# Capacitor creates a higher-priority API 24 foreground resource with the Android robot.
# Override it too, otherwise Android 12+ and package scanners keep displaying the placeholder.
(root / "drawable-anydpi-v24").mkdir(parents=True, exist_ok=True)
(root / "drawable-anydpi-v24" / "ic_launcher_foreground.xml").write_text(foreground, encoding="utf-8")
for name in ("ic_launcher.xml", "ic_launcher_round.xml"):
    (root / "mipmap-anydpi" / name).write_text(legacy, encoding="utf-8")
    (root / "mipmap-anydpi-v26" / name).write_text(adaptive, encoding="utf-8")

# Remove generated Capacitor placeholder PNGs so the vector launcher icon is used at every density.
for folder in root.glob("mipmap-*"):
    if folder.name in ("mipmap-anydpi", "mipmap-anydpi-v26"):
        continue
    for name in ("ic_launcher.png", "ic_launcher_round.png", "ic_launcher_foreground.png"):
        file = folder / name
        if file.exists():
            file.unlink()

print("CRYPTEX AI black launcher icon installed in Android resources.")
