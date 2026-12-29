# Cinematic Wind for Android

This build is based on the Cinematic Wind branch at ff8da3a. It uses the ARM64
Godot 4.7.2 release template and the OpenGL ES 3 compatibility renderer.
The app ID is `com.raghavgrover.kagebound.wind`, so it can coexist with the older
Android game and keeps its own saves. Install the signed APK directly on a
64-bit ARM device running Android 7 or later.

Choose **Road trials** or **Open world**. Drag on the left to move, pushing
to the rim to sprint. Drag on the right to orbit. Tap **Hero** to cycle the
roster. Tap **Wind** to find your next target. In a duel hold **Guard** and
release it to lower your guard. The **Menu** pauses play and provides
graphics and weather controls. In the open world, save there before leaving.
Use **Load** from the same menu on your next visit.

The APK includes the lighter rigged model for every character. Performance
is the default. Balanced raises resolution and enables shadows. Both modes
retain the eight directional dashes, rain, wind, lighting and film toggle.
High-detail desktop models and the shared 4K normal map are excluded.

## Build and test

Use the matching Android release template and configure the Android SDK and
Java paths in Godot. Run from the project root with separate test save data.

```sh
godot --headless --import
godot --headless --fixed-fps 60 -s tests/integration/phone.gd -- --phone
godot --headless --export-release Android /tmp/wind-unsigned.apk
zipalign -P 16 -f 4 /tmp/wind-unsigned.apk /tmp/wind-aligned.apk
apksigner sign --ks "$WIND_KEYSTORE" --out /tmp/wind.apk /tmp/wind-aligned.apk
apksigner verify --verbose /tmp/wind.apk
```

The export preset produces an unsigned intermediate. Keep the release
keystore private and reuse it to sign compatible upgrades. No key or
password is stored in the repository.
