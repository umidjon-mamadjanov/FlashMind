from pathlib import Path

kts = Path("android/app/build.gradle.kts")
groovy = Path("android/app/build.gradle")
gradle = kts if kts.exists() else groovy
if not gradle.exists():
    raise SystemExit("Android app Gradle file was not generated")

text = gradle.read_text()

if gradle == kts:
    if "val keystoreProperties =" not in text:
        text = (
            "import java.io.FileInputStream\n"
            "import java.util.Properties\n\n"
            "val keystoreProperties = Properties()\n"
            "val keystorePropertiesFile = rootProject.file(\"key.properties\")\n"
            "if (keystorePropertiesFile.exists()) {\n"
            "    keystoreProperties.load(FileInputStream(keystorePropertiesFile))\n"
            "}\n\n"
            + text
        )

    if 'create("release")' not in text:
        signing = """
    signingConfigs {
        create("release") {
            keyAlias = keystoreProperties["keyAlias"] as String
            keyPassword = keystoreProperties["keyPassword"] as String
            storeFile = file(keystoreProperties["storeFile"] as String)
            storePassword = keystoreProperties["storePassword"] as String
        }
    }
"""
        text = text.replace("    buildTypes {", signing + "\n    buildTypes {", 1)

    debug_line = 'signingConfig = signingConfigs.getByName("debug")'
    release_line = 'signingConfig = signingConfigs.getByName("release")'
    if release_line not in text:
        if debug_line not in text:
            raise SystemExit("Could not locate generated debug signing config in release build type")
        text = text.replace(debug_line, release_line, 1)
else:
    if "keystoreProperties =" not in text:
        text = (
            "import java.io.FileInputStream\n"
            "import java.util.Properties\n\n"
            "def keystoreProperties = new Properties()\n"
            "def keystorePropertiesFile = rootProject.file('key.properties')\n"
            "if (keystorePropertiesFile.exists()) {\n"
            "    keystoreProperties.load(new FileInputStream(keystorePropertiesFile))\n"
            "}\n\n"
            + text
        )

    if "signingConfigs {" not in text:
        signing = """
    signingConfigs {
        release {
            keyAlias keystoreProperties['keyAlias']
            keyPassword keystoreProperties['keyPassword']
            storeFile file(keystoreProperties['storeFile'])
            storePassword keystoreProperties['storePassword']
        }
    }
"""
        text = text.replace("    buildTypes {", signing + "\n    buildTypes {", 1)

    debug_line = "signingConfig signingConfigs.debug"
    release_line = "signingConfig signingConfigs.release"
    if release_line not in text:
        if debug_line not in text:
            raise SystemExit("Could not locate generated debug signing config in release build type")
        text = text.replace(debug_line, release_line, 1)

gradle.write_text(text)
print(f"Configured release signing in {gradle}")
