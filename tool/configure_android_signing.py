from pathlib import Path
import re

kts = Path("android/app/build.gradle.kts")
groovy = Path("android/app/build.gradle")
gradle = kts if kts.exists() else groovy
if not gradle.exists():
    raise SystemExit("Android app Gradle file was not generated")

text = gradle.read_text()
if kts == gradle:
    imports = 'import java.io.FileInputStream\nimport java.util.Properties\n'
    if "val keystoreProperties =" not in text:
        text = imports + text
        marker = 'android {'
        block = '''
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

'''
        text = text.replace(marker, block + marker, 1)
    if 'create("release")' not in text and 'getByName("release")' not in text:
        signing = '''
    signingConfigs {
        create("release") {
            keyAlias = keystoreProperties["keyAlias"] as String
            keyPassword = keystoreProperties["keyPassword"] as String
            storeFile = file(keystoreProperties["storeFile"] as String)
            storePassword = keystoreProperties["storePassword"] as String
        }
    }

'''
        text = text.replace("    buildTypes {", signing + "    buildTypes {", 1)
    release = re.search(r'release\s*\{', text)
    if not release:
        raise SystemExit("Could not find release build type")
    pos = release.end()
    text = text[:pos] + '\n            signingConfig = signingConfigs.getByName("release")' + text[pos:]
else:
    imports = 'import java.util.Properties\n'
    if "keystoreProperties =" not in text:
        text = imports + text
        block = '''
def keystoreProperties = new Properties()
def keystorePropertiesFile = rootProject.file('key.properties')
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(new FileInputStream(keystorePropertiesFile))
}

'''
        text = text.replace("android {", block + "android {", 1)
    signing = '''
    signingConfigs {
        release {
            keyAlias keystoreProperties['keyAlias']
            keyPassword keystoreProperties['keyPassword']
            storeFile file(keystoreProperties['storeFile'])
            storePassword keystoreProperties['storePassword']
        }
    }
'''
    if "signingConfigs {" not in text:
        text = text.replace("    buildTypes {", signing + "    buildTypes {", 1)
    text = re.sub(r'(release\s*\{)', r'\1\n            signingConfig signingConfigs.release', text, count=1)

gradle.write_text(text)
