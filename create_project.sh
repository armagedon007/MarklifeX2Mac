#!/bin/bash

# Скрипт для создания Xcode проекта MarklifeMac

PROJECT_NAME="MarklifeMac"
BUNDLE_ID="com.marklife.mac"

echo "Creating Xcode project: $PROJECT_NAME"

# Создаем временную директорию для проекта
mkdir -p "$PROJECT_NAME.xcodeproj"

# Создаем project.pbxproj
cat > "$PROJECT_NAME.xcodeproj/project.pbxproj" << 'EOF'
// !$*UTF8*$!
{
	archiveVersion = 1;
	classes = {
	};
	objectVersion = 56;
	objects = {

/* Begin PBXBuildFile section */
		A1000001 /* MarklifeMacApp.swift in Sources */ = {isa = PBXBuildFile; fileRef = A2000001 /* MarklifeMacApp.swift */; };
		A1000002 /* ContentView.swift in Sources */ = {isa = PBXBuildFile; fileRef = A2000002 /* ContentView.swift */; };
		A1000003 /* AppState.swift in Sources */ = {isa = PBXBuildFile; fileRef = A2000003 /* AppState.swift */; };
		A1000004 /* BluetoothManager.swift in Sources */ = {isa = PBXBuildFile; fileRef = A2000004 /* BluetoothManager.swift */; };
		A1000005 /* PrintEngine.swift in Sources */ = {isa = PBXBuildFile; fileRef = A2000005 /* PrintEngine.swift */; };
		A1000006 /* Label.swift in Sources */ = {isa = PBXBuildFile; fileRef = A2000006 /* Label.swift */; };
		A1000007 /* PrinterDevice.swift in Sources */ = {isa = PBXBuildFile; fileRef = A2000007 /* PrinterDevice.swift */; };
		A1000008 /* DevicesView.swift in Sources */ = {isa = PBXBuildFile; fileRef = A2000008 /* DevicesView.swift */; };
		A1000009 /* EditorView.swift in Sources */ = {isa = PBXBuildFile; fileRef = A2000009 /* EditorView.swift */; };
		A1000010 /* HomeView.swift in Sources */ = {isa = PBXBuildFile; fileRef = A2000010 /* HomeView.swift */; };
		A1000011 /* MainTabView.swift in Sources */ = {isa = PBXBuildFile; fileRef = A2000011 /* MainTabView.swift */; };
		A1000012 /* MaterialsView.swift in Sources */ = {isa = PBXBuildFile; fileRef = A2000012 /* MaterialsView.swift */; };
		A1000013 /* ProfileView.swift in Sources */ = {isa = PBXBuildFile; fileRef = A2000013 /* ProfileView.swift */; };
		A1000014 /* SettingsView.swift in Sources */ = {isa = PBXBuildFile; fileRef = A2000014 /* SettingsView.swift */; };
		A1000015 /* TemplatesView.swift in Sources */ = {isa = PBXBuildFile; fileRef = A2000015 /* TemplatesView.swift */; };
/* End PBXBuildFile section */

/* Begin PBXFileReference section */
		A3000001 /* MarklifeMac.app */ = {isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = MarklifeMac.app; sourceTree = BUILT_PRODUCTS_DIR; };
		A2000001 /* MarklifeMacApp.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = MarklifeMacApp.swift; sourceTree = "<group>"; };
		A2000002 /* ContentView.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = ContentView.swift; sourceTree = "<group>"; };
		A2000003 /* AppState.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = AppState.swift; sourceTree = "<group>"; };
		A2000004 /* BluetoothManager.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = BluetoothManager.swift; sourceTree = "<group>"; };
		A2000005 /* PrintEngine.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = PrintEngine.swift; sourceTree = "<group>"; };
		A2000006 /* Label.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = Label.swift; sourceTree = "<group>"; };
		A2000007 /* PrinterDevice.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = PrinterDevice.swift; sourceTree = "<group>"; };
		A2000008 /* DevicesView.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = DevicesView.swift; sourceTree = "<group>"; };
		A2000009 /* EditorView.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = EditorView.swift; sourceTree = "<group>"; };
		A2000010 /* HomeView.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = HomeView.swift; sourceTree = "<group>"; };
		A2000011 /* MainTabView.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = MainTabView.swift; sourceTree = "<group>"; };
		A2000012 /* MaterialsView.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = MaterialsView.swift; sourceTree = "<group>"; };
		A2000013 /* ProfileView.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = ProfileView.swift; sourceTree = "<group>"; };
		A2000014 /* SettingsView.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = SettingsView.swift; sourceTree = "<group>"; };
		A2000015 /* TemplatesView.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = TemplatesView.swift; sourceTree = "<group>"; };
		A2000016 /* Info.plist */ = {isa = PBXFileReference; lastKnownFileType = text.plist.xml; path = Info.plist; sourceTree = "<group>"; };
		A2000017 /* MarklifeMac.entitlements */ = {isa = PBXFileReference; lastKnownFileType = text.plist.entitlements; path = MarklifeMac.entitlements; sourceTree = "<group>"; };
/* End PBXFileReference section */

/* Begin PBXFrameworksBuildPhase section */
		A4000001 /* Frameworks */ = {
			isa = PBXFrameworksBuildPhase;
			buildActionMask = 2147483647;
			files = (
			);
			runOnlyForDeploymentPostprocessing = 0;
		};
/* End PBXFrameworksBuildPhase section */

/* Begin PBXGroup section */
		A5000001 = {
			isa = PBXGroup;
			children = (
				A5000002 /* MarklifeMac */,
				A5000003 /* Products */,
			);
			sourceTree = "<group>";
		};
		A5000002 /* MarklifeMac */ = {
			isa = PBXGroup;
			children = (
				A2000001 /* MarklifeMacApp.swift */,
				A5000004 /* Views */,
				A5000005 /* Core */,
				A5000006 /* Bluetooth */,
				A5000007 /* Print */,
				A5000008 /* Models */,
				A5000009 /* Assets.xcassets */,
				A2000016 /* Info.plist */,
				A2000017 /* MarklifeMac.entitlements */,
			);
			path = MarklifeMac;
			sourceTree = "<group>";
		};
		A5000003 /* Products */ = {
			isa = PBXGroup;
			children = (
				A3000001 /* MarklifeMac.app */,
			);
			name = Products;
			sourceTree = "<group>";
		};
		A5000004 /* Views */ = {
			isa = PBXGroup;
			children = (
				A2000002 /* ContentView.swift */,
				A2000008 /* DevicesView.swift */,
				A2000009 /* EditorView.swift */,
				A2000010 /* HomeView.swift */,
				A2000011 /* MainTabView.swift */,
				A2000012 /* MaterialsView.swift */,
				A2000013 /* ProfileView.swift */,
				A2000014 /* SettingsView.swift */,
				A2000015 /* TemplatesView.swift */,
			);
			path = Views;
			sourceTree = "<group>";
		};
		A5000005 /* Core */ = {
			isa = PBXGroup;
			children = (
				A2000003 /* AppState.swift */,
			);
			path = Core;
			sourceTree = "<group>";
		};
		A5000006 /* Bluetooth */ = {
			isa = PBXGroup;
			children = (
				A2000004 /* BluetoothManager.swift */,
			);
			path = Bluetooth;
			sourceTree = "<group>";
		};
		A5000007 /* Print */ = {
			isa = PBXGroup;
			children = (
				A2000005 /* PrintEngine.swift */,
			);
			path = Print;
			sourceTree = "<group>";
		};
		A5000008 /* Models */ = {
			isa = PBXGroup;
			children = (
				A2000006 /* Label.swift */,
				A2000007 /* PrinterDevice.swift */,
			);
			path = Models;
			sourceTree = "<group>";
		};
		A5000009 /* Assets.xcassets */ = {
			isa = PBXGroup;
			children = (
			);
			path = Assets.xcassets;
			sourceTree = "<group>";
		};
/* End PBXGroup section */

/* Begin PBXNativeTarget section */
		A6000001 /* MarklifeMac */ = {
			isa = PBXNativeTarget;
			buildConfigurationList = A7000001 /* Build configuration list for PBXNativeTarget "MarklifeMac" */;
			buildPhases = (
				A8000001 /* Sources */,
				A4000001 /* Frameworks */,
				A9000001 /* Resources */,
			);
			buildRules = (
			);
			dependencies = (
			);
			name = MarklifeMac;
			productName = MarklifeMac;
			productReference = A3000001 /* MarklifeMac.app */;
			productType = "com.apple.product-type.application";
		};
/* End PBXNativeTarget section */

/* Begin PBXProject section */
		A0000001 /* Project object */ = {
			isa = PBXProject;
			attributes = {
				BuildIndependentTargetsInParallel = 1;
				LastSwiftUpdateCheck = 1500;
				LastUpgradeCheck = 1500;
				TargetAttributes = {
					A6000001 = {
						CreatedOnToolsVersion = 15.0;
					};
				};
			};
			buildConfigurationList = A7000002 /* Build configuration list for PBXProject "MarklifeMac" */;
			compatibilityVersion = "Xcode 14.0";
			developmentRegion = en;
			hasScannedForEncodings = 0;
			knownRegions = (
				en,
				Base,
				ru,
			);
			mainGroup = A5000001;
			productRefGroup = A5000003 /* Products */;
			projectDirPath = "";
			projectRoot = "";
			targets = (
				A6000001 /* MarklifeMac */,
			);
		};
/* End PBXProject section */

/* Begin PBXResourcesBuildPhase section */
		A9000001 /* Resources */ = {
			isa = PBXResourcesBuildPhase;
			buildActionMask = 2147483647;
			files = (
			);
			runOnlyForDeploymentPostprocessing = 0;
		};
/* End PBXResourcesBuildPhase section */

/* Begin PBXSourcesBuildPhase section */
		A8000001 /* Sources */ = {
			isa = PBXSourcesBuildPhase;
			buildActionMask = 2147483647;
			files = (
				A1000001 /* MarklifeMacApp.swift in Sources */,
				A1000002 /* ContentView.swift in Sources */,
				A1000003 /* AppState.swift in Sources */,
				A1000004 /* BluetoothManager.swift in Sources */,
				A1000005 /* PrintEngine.swift in Sources */,
				A1000006 /* Label.swift in Sources */,
				A1000007 /* PrinterDevice.swift in Sources */,
				A1000008 /* DevicesView.swift in Sources */,
				A1000009 /* EditorView.swift in Sources */,
				A1000010 /* HomeView.swift in Sources */,
				A1000011 /* MainTabView.swift in Sources */,
				A1000012 /* MaterialsView.swift in Sources */,
				A1000013 /* ProfileView.swift in Sources */,
				A1000014 /* SettingsView.swift in Sources */,
				A1000015 /* TemplatesView.swift in Sources */,
			);
			runOnlyForDeploymentPostprocessing = 0;
		};
/* End PBXSourcesBuildPhase section */

/* Begin XCBuildConfiguration section */
		A7000003 /* Debug */ = {
			isa = XCBuildConfiguration;
			buildSettings = {
				ALWAYS_SEARCH_USER_PATHS = NO;
				ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS = YES;
				CLANG_ANALYZER_NONNULL = YES;
				CLANG_ANALYZER_NUMBER_OBJECT_CONVERSION = YES_AGGRESSIVE;
				CLANG_CXX_LANGUAGE_STANDARD = "gnu++20";
				CLANG_ENABLE_MODULES = YES;
				CLANG_ENABLE_OBJC_ARC = YES;
				CLANG_ENABLE_OBJC_WEAK = YES;
				CLANG_WARN_BLOCK_CAPTURE_AUTORELEASING = YES;
				CLANG_WARN_BOOL_CONVERSION = YES;
				CLANG_WARN_COMMA = YES;
				CLANG_WARN_CONSTANT_CONVERSION = YES;
				CLANG_WARN_DEPRECATED_OBJC_IMPLEMENTATIONS = YES;
				CLANG_WARN_DIRECT_OBJC_ISA_USAGE = YES_ERROR;
				CLANG_WARN_DOCUMENTATION_COMMENTS = YES;
				CLANG_WARN_EMPTY_BODY = YES;
				CLANG_WARN_ENUM_CONVERSION = YES;
				CLANG_WARN_INFINITE_RECURSION = YES;
				CLANG_WARN_INT_CONVERSION = YES;
				CLANG_WARN_NON_LITERAL_NULL_CONVERSION = YES;
				CLANG_WARN_OBJC_IMPLICIT_RETAIN_SELF = YES;
				CLANG_WARN_OBJC_LITERAL_CONVERSION = YES;
				CLANG_WARN_OBJC_ROOT_CLASS = YES_ERROR;
				CLANG_WARN_QUOTED_INCLUDE_IN_FRAMEWORK_HEADER = YES;
				CLANG_WARN_RANGE_LOOP_ANALYSIS = YES;
				CLANG_WARN_STRICT_PROTOTYPES = YES;
				CLANG_WARN_SUSPICIOUS_MOVE = YES;
				CLANG_WARN_UNGUARDED_AVAILABILITY = YES_AGGRESSIVE;
				CLANG_WARN_UNREACHABLE_CODE = YES;
				CLANG_WARN__DUPLICATE_METHOD_MATCH = YES;
				COPY_PHASE_STRIP = NO;
				DEBUG_INFORMATION_FORMAT = dwarf;
				ENABLE_STRICT_OBJC_MSGSEND = YES;
				ENABLE_TESTABILITY = YES;
				ENABLE_USER_SCRIPT_SANDBOXING = YES;
				GCC_C_LANGUAGE_STANDARD = gnu17;
				GCC_DYNAMIC_NO_PIC = NO;
				GCC_NO_COMMON_BLOCKS = YES;
				GCC_OPTIMIZATION_LEVEL = 0;
				GCC_PREPROCESSOR_DEFINITIONS = (
					"DEBUG=1",
					"$(inherited)",
				);
				GCC_WARN_64_TO_32_BIT_CONVERSION = YES;
				GCC_WARN_ABOUT_RETURN_TYPE = YES_ERROR;
				GCC_WARN_UNDECLARED_SELECTOR = YES;
				GCC_WARN_UNINITIALIZED_AUTOS = YES_AGGRESSIVE;
				GCC_WARN_UNUSED_FUNCTION = YES;
				GCC_WARN_UNUSED_VARIABLE = YES;
				LOCALIZATION_PREFERS_STRING_CATALOGS = YES;
				MACOSX_DEPLOYMENT_TARGET = 13.0;
				MTL_ENABLE_DEBUG_INFO = INCLUDE_SOURCE;
				MTL_FAST_MATH = YES;
				ONLY_ACTIVE_ARCH = YES;
				SDKROOT = macosx;
				SWIFT_ACTIVE_COMPILATION_CONDITIONS = "DEBUG $(inherited)";
				SWIFT_OPTIMIZATION_LEVEL = "-Onone";
			};
			name = Debug;
		};
		A7000004 /* Release */ = {
			isa = XCBuildConfiguration;
			buildSettings = {
				ALWAYS_SEARCH_USER_PATHS = NO;
				ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS = YES;
				CLANG_ANALYZER_NONNULL = YES;
				CLANG_ANALYZER_NUMBER_OBJECT_CONVERSION = YES_AGGRESSIVE;
				CLANG_CXX_LANGUAGE_STANDARD = "gnu++20";
				CLANG_ENABLE_MODULES = YES;
				CLANG_ENABLE_OBJC_ARC = YES;
				CLANG_ENABLE_OBJC_WEAK = YES;
				CLANG_WARN_BLOCK_CAPTURE_AUTORELEASING = YES;
				CLANG_WARN_BOOL_CONVERSION = YES;
				CLANG_WARN_COMMA = YES;
				CLANG_WARN_CONSTANT_CONVERSION = YES;
				CLANG_WARN_DEPRECATED_OBJC_IMPLEMENTATIONS = YES;
				CLANG_WARN_DIRECT_OBJC_ISA_USAGE = YES_ERROR;
				CLANG_WARN_DOCUMENTATION_COMMENTS = YES;
				CLANG_WARN_EMPTY_BODY = YES;
				CLANG_WARN_ENUM_CONVERSION = YES;
				CLANG_WARN_INFINITE_RECURSION = YES;
				CLANG_WARN_INT_CONVERSION = YES;
				CLANG_WARN_NON_LITERAL_NULL_CONVERSION = YES;
				CLANG_WARN_OBJC_IMPLICIT_RETAIN_SELF = YES;
				CLANG_WARN_OBJC_LITERAL_CONVERSION = YES;
				CLANG_WARN_OBJC_ROOT_CLASS = YES_ERROR;
				CLANG_WARN_QUOTED_INCLUDE_IN_FRAMEWORK_HEADER = YES;
				CLANG_WARN_RANGE_LOOP_ANALYSIS = YES;
				CLANG_WARN_STRICT_PROTOTYPES = YES;
				CLANG_WARN_SUSPICIOUS_MOVE = YES;
				CLANG_WARN_UNGUARDED_AVAILABILITY = YES_AGGRESSIVE;
				CLANG_WARN_UNREACHABLE_CODE = YES;
				CLANG_WARN__DUPLICATE_METHOD_MATCH = YES;
				COPY_PHASE_STRIP = NO;
				DEBUG_INFORMATION_FORMAT = "dwarf-with-dsym";
				ENABLE_NS_ASSERTIONS = NO;
				ENABLE_STRICT_OBJC_MSGSEND = YES;
				ENABLE_USER_SCRIPT_SANDBOXING = YES;
				GCC_C_LANGUAGE_STANDARD = gnu17;
				GCC_NO_COMMON_BLOCKS = YES;
				GCC_WARN_64_TO_32_BIT_CONVERSION = YES;
				GCC_WARN_ABOUT_RETURN_TYPE = YES_ERROR;
				GCC_WARN_UNDECLARED_SELECTOR = YES;
				GCC_WARN_UNINITIALIZED_AUTOS = YES_AGGRESSIVE;
				GCC_WARN_UNUSED_FUNCTION = YES;
				GCC_WARN_UNUSED_VARIABLE = YES;
				LOCALIZATION_PREFERS_STRING_CATALOGS = YES;
				MACOSX_DEPLOYMENT_TARGET = 13.0;
				MTL_ENABLE_DEBUG_INFO = NO;
				MTL_FAST_MATH = YES;
				SDKROOT = macosx;
				SWIFT_COMPILATION_MODE = wholemodule;
			};
			name = Release;
		};
		A7000005 /* Debug */ = {
			isa = XCBuildConfiguration;
			buildSettings = {
				ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;
				ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME = AccentColor;
				CODE_SIGN_ENTITLEMENTS = MarklifeMac/MarklifeMac.entitlements;
				CODE_SIGN_STYLE = Automatic;
				COMBINE_HIDPI_IMAGES = YES;
				CURRENT_PROJECT_VERSION = 1;
				DEVELOPMENT_ASSET_PATHS = "";
				ENABLE_PREVIEWS = YES;
				GENERATE_INFOPLIST_FILE = NO;
				INFOPLIST_FILE = MarklifeMac/Info.plist;
				INFOPLIST_KEY_NSHumanReadableCopyright = "";
				INFOPLIST_KEY_NSBluetoothAlwaysUsageDescription = "MarklifeMac needs Bluetooth access to connect to printers";
				LD_RUNPATH_SEARCH_PATHS = (
					"$(inherited)",
					"@executable_path/../Frameworks",
				);
				MARKETING_VERSION = 1.0;
				PRODUCT_BUNDLE_IDENTIFIER = com.marklife.mac;
				PRODUCT_NAME = "$(TARGET_NAME)";
				SWIFT_EMIT_LOC_STRINGS = YES;
				SWIFT_VERSION = 5.0;
			};
			name = Debug;
		};
		A7000006 /* Release */ = {
			isa = XCBuildConfiguration;
			buildSettings = {
				ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;
				ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME = AccentColor;
				CODE_SIGN_ENTITLEMENTS = MarklifeMac/MarklifeMac.entitlements;
				CODE_SIGN_STYLE = Automatic;
				COMBINE_HIDPI_IMAGES = YES;
				CURRENT_PROJECT_VERSION = 1;
				DEVELOPMENT_ASSET_PATHS = "";
				ENABLE_PREVIEWS = YES;
				GENERATE_INFOPLIST_FILE = NO;
				INFOPLIST_FILE = MarklifeMac/Info.plist;
				INFOPLIST_KEY_NSHumanReadableCopyright = "";
				INFOPLIST_KEY_NSBluetoothAlwaysUsageDescription = "MarklifeMac needs Bluetooth access to connect to printers";
				LD_RUNPATH_SEARCH_PATHS = (
					"$(inherited)",
					"@executable_path/../Frameworks",
				);
				MARKETING_VERSION = 1.0;
				PRODUCT_BUNDLE_IDENTIFIER = com.marklife.mac;
				PRODUCT_NAME = "$(TARGET_NAME)";
				SWIFT_EMIT_LOC_STRINGS = YES;
				SWIFT_VERSION = 5.0;
			};
			name = Release;
		};
/* End XCBuildConfiguration section */

/* Begin XCConfigurationList section */
		A7000001 /* Build configuration list for PBXNativeTarget "MarklifeMac" */ = {
			isa = XCConfigurationList;
			buildConfigurations = (
				A7000005 /* Debug */,
				A7000006 /* Release */,
			);
			defaultConfigurationIsVisible = 0;
			defaultConfigurationName = Release;
		};
		A7000002 /* Build configuration list for PBXProject "MarklifeMac" */ = {
			isa = XCConfigurationList;
			buildConfigurations = (
				A7000003 /* Debug */,
				A7000004 /* Release */,
			);
			defaultConfigurationIsVisible = 0;
			defaultConfigurationName = Release;
		};
/* End XCConfigurationList section */
	};
	rootObject = A0000001 /* Project object */;
}
EOF

echo "✅ Xcode project created successfully!"
echo ""
echo "To open the project, run:"
echo "  open $PROJECT_NAME.xcodeproj"
