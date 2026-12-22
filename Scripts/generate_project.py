#!/usr/bin/env python3
"""Generate the local Xcode project using only Python's standard library."""
from pathlib import Path
import hashlib
import json

ROOT = Path(__file__).resolve().parents[1]
def uid(value):
    return hashlib.sha256(value.encode()).hexdigest()[:24].upper()
def quote(value):
    return json.dumps(str(value))

objects = {}
def add(key, body):
    objects[uid(key)] = body
    return uid(key)

source_refs, source_builds, resource_refs, resource_builds = [], [], [], []
for path in sorted((ROOT / 'Sources').rglob('*')):
    if not path.is_file() or 'ApertureCore' in path.parts:
        continue
    relative = str(path.relative_to(ROOT))
    if path.suffix == '.swift':
        ref = add(relative, f'isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = {quote(relative)}; sourceTree = SOURCE_ROOT;')
        build = add('build:' + relative, f'isa = PBXBuildFile; fileRef = {ref};')
        source_refs.append(ref); source_builds.append((relative, build))
    elif 'Resources' in path.parts:
        ref = add(relative, f'isa = PBXFileReference; path = {quote(relative)}; sourceTree = SOURCE_ROOT;')
        build = add('build:' + relative, f'isa = PBXBuildFile; fileRef = {ref};')
        resource_refs.append(ref); resource_builds.append(build)

catalog = 'Aperture-Icons.xcassets'
ref = add(catalog, f'isa = PBXFileReference; lastKnownFileType = folder.assetcatalog; path = {quote(catalog)}; sourceTree = SOURCE_ROOT;')
build = add('build:' + catalog, f'isa = PBXBuildFile; fileRef = {ref};')
resource_refs.append(ref); resource_builds.append(build)

framework_builds, framework_refs = [], []
frameworks = ['AVFoundation', 'AVKit', 'AudioToolbox', 'CoreAudio', 'CoreVideo', 'CoreMedia', 'CoreFoundation', 'CoreGraphics', 'CoreText', 'Metal', 'QuartzCore', 'MediaPlayer', 'Security', 'SystemConfiguration']
paths = [('Vendor/MPVKit.xcframework', 'SOURCE_ROOT', 'wrapper.xcframework')]
paths += [(f'System/Library/Frameworks/{x}.framework', 'SDKROOT', 'wrapper.framework') for x in frameworks]
paths += [(f'usr/lib/lib{x}.tbd', 'SDKROOT', 'sourcecode.text-based-dylib-definition') for x in ['bz2', 'iconv', 'expat', 'resolv', 'xml2', 'z', 'c++']]
for path, tree, kind in paths:
    ref = add(path, f'isa = PBXFileReference; lastKnownFileType = {quote(kind)}; path = {quote(path)}; sourceTree = {tree};')
    build = add('build:' + path, f'isa = PBXBuildFile; fileRef = {ref};')
    framework_refs.append(ref); framework_builds.append(build)

def listing(ids):
    return '(' + ','.join(ids) + (',' if ids else '') + ')'

product = add('product', 'isa = PBXFileReference; explicitFileType = wrapper.application; path = Aperture.app; sourceTree = BUILT_PRODUCTS_DIR;')
sources = add('sources', f'isa = PBXGroup; name = Sources; children = {listing(source_refs)}; sourceTree = "<group>";')
resources = add('resources', f'isa = PBXGroup; name = Resources; children = {listing(resource_refs)}; sourceTree = "<group>";')
fwgroup = add('frameworks', f'isa = PBXGroup; name = Frameworks; children = {listing(framework_refs)}; sourceTree = "<group>";')
products = add('products', f'isa = PBXGroup; name = Products; children = ({product},); sourceTree = "<group>";')
main = add('main', f'isa = PBXGroup; children = ({sources},{resources},{fwgroup},{products},); sourceTree = "<group>";')
tv_sources = [b for p,b in source_builds if '/Mobile/' not in p]
ios_excluded = {'ApertureApp.swift','MainView.swift','LoginView.swift','HomeShelf.swift','SeriesEpisodesView.swift','PlayerScreen.swift','PlaybackTimeline.swift','PlaybackTrackPicker.swift','QuickConnectView.swift'}
ios_sources = [b for p,b in source_builds if Path(p).name not in ios_excluded]
core_ref = add('core_package', 'isa = XCLocalSwiftPackageReference; relativePath = ".";')
core_product = add('core_product', 'isa = XCSwiftPackageProductDependency; productName = ApertureCore;')
core_build = add('core_build', f'isa = PBXBuildFile; productRef = {core_product};')
framework_builds.append(core_build)
source_phase = add('source_phase', f'isa = PBXSourcesBuildPhase; buildActionMask = 2147483647; files = {listing(tv_sources)}; runOnlyForDeploymentPostprocessing = 0;')
resource_phase = add('resource_phase', f'isa = PBXResourcesBuildPhase; buildActionMask = 2147483647; files = {listing(resource_builds)}; runOnlyForDeploymentPostprocessing = 0;')
framework_phase = add('framework_phase', f'isa = PBXFrameworksBuildPhase; buildActionMask = 2147483647; files = {listing(framework_builds)}; runOnlyForDeploymentPostprocessing = 0;')

def configs(prefix, target=False, ios=False):
    result = []
    for mode in ['Debug', 'Release']:
        settings = {
            'SDKROOT': 'appletvos', 'TVOS_DEPLOYMENT_TARGET': '26.0', 'SWIFT_VERSION': '5.0',
            'ONLY_ACTIVE_ARCH': 'YES' if mode == 'Debug' else 'NO',
            'CLANG_ENABLE_MODULES': 'YES', 'CLANG_ENABLE_OBJC_ARC': 'YES',
            'SWIFT_OPTIMIZATION_LEVEL': '-Onone' if mode == 'Debug' else '-O',
            'DEBUG_INFORMATION_FORMAT': 'dwarf' if mode == 'Debug' else 'dwarf-with-dsym',
            'ENABLE_TESTABILITY': 'YES' if mode == 'Debug' else 'NO',
        }
        if target:
            settings.update({
                'PRODUCT_NAME': 'Aperture', 'PRODUCT_BUNDLE_IDENTIFIER': 'local.aperture.tv',
                'ASSETCATALOG_COMPILER_APPICON_NAME': 'Aperture',
                'TARGETED_DEVICE_FAMILY': '3', 'SUPPORTED_PLATFORMS': 'appletvos appletvsimulator',
                'INFOPLIST_FILE': 'Configuration/Info.plist', 'GENERATE_INFOPLIST_FILE': 'NO',
                'CODE_SIGN_STYLE': 'Automatic', 'SWIFT_EMIT_LOC_STRINGS': 'YES',
                'CODE_SIGN_ENTITLEMENTS': 'Configuration/Aperture.entitlements',
                'LD_RUNPATH_SEARCH_PATHS': '$(inherited) @executable_path/Frameworks',
                'OTHER_LDFLAGS': '$(inherited) -ObjC', 'SWIFT_ACTIVE_COMPILATION_CONDITIONS': 'DEBUG' if mode == 'Debug' else '',
            })
        if ios:
            settings.update({'SDKROOT': 'iphoneos', 'IPHONEOS_DEPLOYMENT_TARGET': '26.0', 'PRODUCT_NAME': 'Aperture-iOS', 'PRODUCT_BUNDLE_IDENTIFIER': 'local.aperture.ios', 'TARGETED_DEVICE_FAMILY': '1,2', 'SUPPORTED_PLATFORMS': 'iphoneos iphonesimulator', 'INFOPLIST_FILE': 'Configuration/Info-iOS.plist', 'SUPPORTS_MACCATALYST': 'NO', 'SUPPORTS_MAC_DESIGNED_FOR_IPHONE_IPAD': 'NO'})
            settings['CODE_SIGN_ENTITLEMENTS'] = 'Configuration/Aperture-iOS.entitlements'
            settings['ASSETCATALOG_COMPILER_APPICON_NAME'] = 'Aperture-iOS'
            settings.pop('TVOS_DEPLOYMENT_TARGET', None)
        text = ' '.join(f'{key} = {quote(value)};' for key, value in settings.items())
        result.append(add(prefix + mode, f'isa = XCBuildConfiguration; name = {mode}; buildSettings = {{ {text} }};'))
    return add(prefix + 'configs', f'isa = XCConfigurationList; buildConfigurations = {listing(result)}; defaultConfigurationIsVisible = 0; defaultConfigurationName = Release;')

target_configs = configs('target:', True)
project_configs = configs('project:')
target = add('target', f'isa = PBXNativeTarget; name = Aperture; productName = Aperture; productReference = {product}; productType = "com.apple.product-type.application"; buildConfigurationList = {target_configs}; buildPhases = ({source_phase},{framework_phase},{resource_phase},); buildRules = (); dependencies = (); packageProductDependencies = ({core_product},);')
ios_product = add('ios_product', 'isa = PBXFileReference; explicitFileType = wrapper.application; path = "Aperture-iOS.app"; sourceTree = BUILT_PRODUCTS_DIR;')
objects[products] = objects[products].replace(f'({product},)', f'({product},{ios_product},)')
ios_phase = add('ios_sources', f'isa = PBXSourcesBuildPhase; buildActionMask = 2147483647; files = {listing(ios_sources)}; runOnlyForDeploymentPostprocessing = 0;')
ios_configs = configs('ios:', True, True)
ios_target = add('ios_target', f'isa = PBXNativeTarget; name = "Aperture-iOS"; productName = "Aperture-iOS"; productReference = {ios_product}; productType = "com.apple.product-type.application"; buildConfigurationList = {ios_configs}; buildPhases = ({ios_phase},{framework_phase},{resource_phase},); buildRules = (); dependencies = (); packageProductDependencies = ({core_product},);')
project = add('project', f'isa = PBXProject; attributes = {{ LastUpgradeCheck = 2720; }}; buildConfigurationList = {project_configs}; compatibilityVersion = "Xcode 14.0"; developmentRegion = fr; knownRegions = (fr,en,Base,); mainGroup = {main}; productRefGroup = {products}; projectDirPath = ""; projectRoot = ""; targets = ({target},{ios_target},); packageReferences = ({core_ref},);')
directory = ROOT / 'Aperture.xcodeproj'
directory.mkdir(exist_ok=True)
contents = '\n'.join(f'{key} = {{ {body} }};' for key, body in sorted(objects.items()))
(directory / 'project.pbxproj').write_text('// !$*UTF8*$!\n{ archiveVersion = 1; classes = {}; objectVersion = 56; objects = {\n' + contents + '\n}; rootObject = ' + project + '; }\n')
schemes = directory / 'xcshareddata/xcschemes'
schemes.mkdir(parents=True, exist_ok=True)
reference = f'<BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{target}" BuildableName="Aperture.app" BlueprintName="Aperture" ReferencedContainer="container:Aperture.xcodeproj"/>'
(schemes / 'Aperture.xcscheme').write_text(f'''<?xml version="1.0" encoding="UTF-8"?>
<Scheme LastUpgradeVersion="2720" version="1.3">
 <BuildAction parallelizeBuildables="YES" buildImplicitDependencies="YES"><BuildActionEntries><BuildActionEntry buildForTesting="YES" buildForRunning="YES" buildForProfiling="YES" buildForArchiving="YES" buildForAnalyzing="YES">{reference}</BuildActionEntry></BuildActionEntries></BuildAction>
 <TestAction buildConfiguration="Debug" shouldUseLaunchSchemeArgsEnv="YES"/>
 <LaunchAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.IDEFoundation.Launcher.LLDB" launchStyle="0" useCustomWorkingDirectory="NO" ignoresPersistentStateOnLaunch="NO" debugDocumentVersioning="YES" allowLocationSimulation="NO"><BuildableProductRunnable runnableDebuggingMode="0">{reference}</BuildableProductRunnable></LaunchAction>
 <ProfileAction buildConfiguration="Release" shouldUseLaunchSchemeArgsEnv="YES" savedToolIdentifier="" useCustomWorkingDirectory="NO" debugDocumentVersioning="YES"><BuildableProductRunnable runnableDebuggingMode="0">{reference}</BuildableProductRunnable></ProfileAction>
 <AnalyzeAction buildConfiguration="Debug"/>
 <ArchiveAction buildConfiguration="Release" revealArchiveInOrganizer="YES"/>
</Scheme>
''')
print(f'Generated {directory.name}: {len(source_builds)} Swift files, {len(resource_builds)} resources.')

mobile_scheme = (schemes / 'Aperture.xcscheme').read_text().replace(target, ios_target).replace('Aperture.app', 'Aperture-iOS.app').replace('BlueprintName="Aperture"', 'BlueprintName="Aperture-iOS"')
(schemes / 'Aperture-iOS.xcscheme').write_text(mobile_scheme)
