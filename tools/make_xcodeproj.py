"""Reproducibly write the minimal native iOS project (no XcodeGen dependency)."""
from pathlib import Path
import hashlib
root=Path(__file__).resolve().parent.parent
def ID(name): return hashlib.sha256(name.encode()).hexdigest()[:24].upper()
def q(t): return '"'+t.replace('\\','\\\\').replace('"','\\"')+'"'
def arr(a): return "( "+", ".join(a)+", )" if a else "()"
obj={}
def add(n,isa,**kw):
    obj[ID(n)]={'isa':isa,**kw};return ID(n)
def ref(n):return ID(n)
sources=['Core/Game.swift','ZabutonJump/StageArt.swift','ZabutonJump/Session.swift','ZabutonJump/ZabutonJumpApp.swift']
resources=['ZabutonJump/Assets.xcassets','ZabutonJump/PrivacyInfo.xcprivacy']+[str(p.relative_to(root)) for p in sorted((root/'ZabutonJump/Sounds').glob('*.wav'))]
types={'.swift':'sourcecode.swift','.xcassets':'folder.assetcatalog','.xcprivacy':'text.xml','.wav':'audio.wav'}
for p in sources+resources:
    add(p,'PBXFileReference',lastKnownFileType=types[Path(p).suffix],path=q(p),sourceTree='"<group>"')
    add('build:'+p,'PBXBuildFile',fileRef=ref(p))
prod=add('product','PBXFileReference',explicitFileType='wrapper.application',includeInIndex='0',path='ZabutonJump.app',sourceTree='BUILT_PRODUCTS_DIR')
pg=add('products','PBXGroup',children=arr([prod]),name='Products',sourceTree='"<group>"')
main=add('main','PBXGroup',children=arr([ref(p) for p in sources+resources]+[pg]),sourceTree='"<group>"')
src=add('src','PBXSourcesBuildPhase',buildActionMask='2147483647',files=arr([ref('build:'+p) for p in sources]),runOnlyForDeploymentPostprocessing='0')
res=add('res','PBXResourcesBuildPhase',buildActionMask='2147483647',files=arr([ref('build:'+p) for p in resources]),runOnlyForDeploymentPostprocessing='0')
fw=add('fw','PBXFrameworksBuildPhase',buildActionMask='2147483647',files='()',runOnlyForDeploymentPostprocessing='0')
def config(name,settings):
    return add(name,'XCBuildConfiguration',name=name.split(':')[-1],buildSettings='{ '+' '.join(f'{k} = {v};' for k,v in settings.items())+' }')
projcfg={'IPHONEOS_DEPLOYMENT_TARGET':'17.0','SDKROOT':'iphoneos','SWIFT_VERSION':'5.0','CLANG_ENABLE_MODULES':'YES'}
targetcfg={'ASSETCATALOG_COMPILER_APPICON_NAME':'AppIcon','CODE_SIGN_STYLE':'Automatic','CURRENT_PROJECT_VERSION':'1','GENERATE_INFOPLIST_FILE':'YES','INFOPLIST_KEY_CFBundleDisplayName':q('座布団ジャンプ'),'INFOPLIST_KEY_UILaunchScreen_Generation':'YES','INFOPLIST_KEY_UIApplicationSceneManifest_Generation':'YES','INFOPLIST_KEY_UISupportedInterfaceOrientations':'UIInterfaceOrientationPortrait','INFOPLIST_KEY_ITSAppUsesNonExemptEncryption':'NO','IPHONEOS_DEPLOYMENT_TARGET':'17.0','LD_RUNPATH_SEARCH_PATHS':arr(['"$(inherited)"','"@executable_path/Frameworks"']),'MARKETING_VERSION':'1.0','PRODUCT_BUNDLE_IDENTIFIER':'com.fumiakimogi.zabutonjump','PRODUCT_NAME':'"$(TARGET_NAME)"','SWIFT_VERSION':'5.0','TARGETED_DEVICE_FAMILY':'1','SUPPORTED_PLATFORMS':'"iphoneos iphonesimulator"'}
def configs(prefix,bs):
    ds=dict(bs,SWIFT_ACTIVE_COMPILATION_CONDITIONS='DEBUG',SWIFT_OPTIMIZATION_LEVEL='"-Onone"')
    rs=dict(bs,SWIFT_COMPILATION_MODE='wholemodule')
    return add(prefix+'list','XCConfigurationList',buildConfigurations=arr([config(prefix+':Debug',ds),config(prefix+':Release',rs)]),defaultConfigurationIsVisible='0',defaultConfigurationName='Release')
pc=configs('project',projcfg);tc=configs('target',targetcfg)
target=add('target','PBXNativeTarget',buildConfigurationList=tc,buildPhases=arr([src,fw,res]),buildRules='()',dependencies='()',name='ZabutonJump',productName='ZabutonJump',productReference=prod,productType='"com.apple.product-type.application"')
project=add('project','PBXProject',attributes='{ LastSwiftUpdateCheck = 1600; LastUpgradeCheck = 1600; }',buildConfigurationList=pc,compatibilityVersion='"Xcode 14.0"',developmentRegion='ja',hasScannedForEncodings='0',knownRegions=arr(['ja','en','Base']),mainGroup=main,productRefGroup=pg,projectDirPath='""',projectRoot='""',targets=arr([target]))
p=root/'ZabutonJump.xcodeproj/project.pbxproj'
p.write_text('// !$*UTF8*$!\n{\narchiveVersion = 1;\nclasses = {};\nobjectVersion = 56;\nobjects = {\n'+''.join(f'{i} = {{ '+' '.join(f'{k} = {v};' for k,v in kv.items())+' };\n' for i,kv in obj.items())+'};\nrootObject = '+project+';\n}\n')
scheme=f'''<?xml version="1.0" encoding="UTF-8"?>
<Scheme LastUpgradeVersion="1600" version="1.7">
<BuildAction parallelizeBuildables="YES" buildImplicitDependencies="YES"><BuildActionEntries><BuildActionEntry buildForTesting="YES" buildForRunning="YES" buildForProfiling="YES" buildForArchiving="YES" buildForAnalyzing="YES"><BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{target}" BuildableName="ZabutonJump.app" BlueprintName="ZabutonJump" ReferencedContainer="container:ZabutonJump.xcodeproj"/></BuildActionEntry></BuildActionEntries></BuildAction>
<TestAction buildConfiguration="Debug" shouldUseLaunchSchemeArgsEnv="YES"/>
<LaunchAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.DebuggerFoundation.Launcher.LLDB" launchStyle="0" useCustomWorkingDirectory="NO" ignoresPersistentStateOnLaunch="NO" debugDocumentVersioning="YES" allowLocationSimulation="YES"><BuildableProductRunnable runnableDebuggingMode="0"><BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{target}" BuildableName="ZabutonJump.app" BlueprintName="ZabutonJump" ReferencedContainer="container:ZabutonJump.xcodeproj"/></BuildableProductRunnable></LaunchAction>
<ProfileAction buildConfiguration="Release" shouldUseLaunchSchemeArgsEnv="YES" savedToolIdentifier="" useCustomWorkingDirectory="NO" debugDocumentVersioning="YES"/><AnalyzeAction buildConfiguration="Debug"/><ArchiveAction buildConfiguration="Release" revealArchiveInOrganizer="YES"/>
</Scheme>'''
(root/'ZabutonJump.xcodeproj/xcshareddata/xcschemes/ZabutonJump.xcscheme').write_text(scheme)
