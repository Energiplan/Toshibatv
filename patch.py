import pathlib, shutil, sys
root = pathlib.Path(sys.argv[1]) / "launcher/app/src/main"
here = pathlib.Path(__file__).resolve().parent

def replace(path, old, new):
    p = root / path
    s = p.read_text(encoding="utf-8")
    if s.count(old) != 1:
        sys.exit(f"{path}: hittade {s.count(old)} träffar på {old!r}, väntade 1")
    p.write_text(s.replace(old, new), encoding="utf-8")

net = '<uses-permission android:name="android.permission.ACCESS_NETWORK_STATE" />'
replace("AndroidManifest.xml", net, net + '\n    <uses-permission android:name="android.permission.INTERNET" />')
j = "java/com/gathin/tvhome/MainActivity.java"
line = "greeting = findViewById(R.id.greeting);"
replace(j, line, line + "\n        Weather.attach(this);")
shutil.copy(here / "Weather.java", root / "java/com/gathin/tvhome/Weather.java")
for name, value in (("latitude", "57.72"), ("longitude", "13.09")):
    replace("res/values/config.xml", f'<string name="{name}" translatable="false"></string>',
            f'<string name="{name}" translatable="false">{value}</string>')
replace("res/values-sv/strings.xml", '<string name="good_night">God natt</string>',
        '<string name="good_night">Dags att sova?</string>')
replace("res/values-sv/strings.xml", '<string name="app_library">Appbibliotek</string>',
        '<string name="app_library">Övriga appar</string>')
# Signera alltid med samma nyckel, annars går appen inte att uppdatera på tv:n.
with open(root.parents[1] / "build.gradle", "a", encoding="utf-8") as g:
    g.write("\nandroid.signingConfigs.debug {\n"
            "    storeFile rootProject.file('../../debug.keystore')\n"
            "    storePassword 'android'\n    keyAlias 'androiddebugkey'\n    keyPassword 'android'\n}\n")
print("Ändringarna är inlagda.")
