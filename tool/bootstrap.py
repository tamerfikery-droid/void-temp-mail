#!/usr/bin/env python3
"""Generate standard Flutter Android wrapper with the actual installed SDK; never overwrite source."""
from pathlib import Path
import shutil, subprocess, tempfile, re, sys
root=Path(__file__).resolve().parent.parent
flutter=shutil.which('flutter')
if not flutter: sys.exit('Flutter SDK is missing. Install it and add flutter/bin to PATH.')
with tempfile.TemporaryDirectory() as t:
    p=Path(t)/'void_temp_mail'
    cmd=[flutter,'create','--platforms=android','--org','com.voidstudio','--project-name','tempmail','--no-pub',str(p)]
    if sys.platform=='win32': subprocess.run(subprocess.list2cmdline(cmd),shell=True,check=True)
    else: subprocess.run(cmd,check=True)
    dest=root/'android'
    if not dest.exists(): shutil.copytree(p/'android',dest)
    if not (root/'.metadata').exists() and (p/'.metadata').exists(): shutil.copy2(p/'.metadata',root/'.metadata')
    shutil.copytree(root/'android_overlay',dest,dirs_exist_ok=True)
    app=dest/'app'
    gradle=app/'build.gradle.kts'
    if not gradle.exists(): sys.exit('Expected Kotlin Gradle template; use Flutter 3.38.x.')
    s=gradle.read_text(encoding='utf8')
    for k,v in {'compileSdk':'36','targetSdk':'36','minSdk':'23'}.items():
        s,n=re.subn(rf'(?m)^(\s*{k}\s*=\s*)[^\n]+',rf'\g<1>{v}',s)
        if n!=1: sys.exit(f'Check {k} in {gradle}')
    if 'androidx.core:core-ktx:1.15.0' not in s: s+='\ndependencies { implementation("androidx.core:core-ktx:1.15.0"); implementation("androidx.appcompat:appcompat:1.7.0") }\n'
    # Never use debug signing for a purported Play release. Test using --debug.
    s=s.replace('signingConfig = signingConfigs.getByName("debug")','// Configure a private upload key before building a Play release.')
    gradle.write_text(s,encoding='utf8')
    if (dest/'local.properties').exists(): (dest/'local.properties').unlink()
    print('Android wrapper generated. Run flutter pub get, flutter analyze, flutter test, flutter build apk --debug.')
