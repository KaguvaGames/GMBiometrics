{
  "$GMExtension": "",
  "%Name": "GMBiometrics",
  "androidactivityinject": null,
  "androidclassname": "GMBiometrics",
  "androidcodeinjection": "",
  "androidinject": null,
  "androidmanifestinject": null,
  "androidPermissions": [
    "android.permission.USE_BIOMETRIC",
    "android.permission.USE_FINGERPRINT"
  ],
  "androidProps": true,
  "androidsourcedir": "",
  "author": "",
  "classname": "GMBiometrics",
  "copyToTargets": -1,
  "description": "Biometric unlock (Face ID, Touch ID, fingerprint, Windows Hello) and secure key-value storage",
  "exportToGame": true,
  "extensionVersion": "1.0.0",
  "files": [
    {
      "$GMExtensionFile": "v1",
      "%Name": "",
      "constants": [],
      "copyToTargets": -1,
      "filename": "GMBiometrics.ext",
      "final": "biometrics_shutdown",
      "functions": [
        {
          "$GMExtensionFunction": "",
          "%Name": "__biometrics_get_info",
          "argCount": 2,
          "args": [
            1,
            2
          ],
          "documentation": "@param {Pointer} _ret_buffer\n@param {Real} _ret_buffer_length\n@returns {Real}",
          "externalName": "__EXT_NATIVE__biometrics_get_info",
          "help": "",
          "hidden": true,
          "kind": 4,
          "name": "__biometrics_get_info",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "biometrics_can_authenticate",
          "argCount": 2,
          "args": [
            2,
            2
          ],
          "documentation": "@param {Real} allow_device_credential\n@param {Real} strength\n@returns {Real}",
          "externalName": "__EXT_NATIVE__biometrics_can_authenticate",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "biometrics_can_authenticate",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__biometrics_authenticate",
          "argCount": 2,
          "args": [
            1,
            2
          ],
          "documentation": "@param {Pointer} _arg_buffer\n@param {Real} _arg_buffer_length\n@returns {Real}",
          "externalName": "__EXT_NATIVE__biometrics_authenticate",
          "help": "",
          "hidden": true,
          "kind": 4,
          "name": "__biometrics_authenticate",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "biometrics_cancel",
          "argCount": 0,
          "args": [],
          "documentation": "@returns {Real}",
          "externalName": "__EXT_NATIVE__biometrics_cancel",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "biometrics_cancel",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "biometrics_is_busy",
          "argCount": 0,
          "args": [],
          "documentation": "@returns {Real}",
          "externalName": "__EXT_NATIVE__biometrics_is_busy",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "biometrics_is_busy",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__biometrics_storage_set",
          "argCount": 2,
          "args": [
            1,
            2
          ],
          "documentation": "@param {Pointer} _arg_buffer\n@param {Real} _arg_buffer_length\n@returns {Real}",
          "externalName": "__EXT_NATIVE__biometrics_storage_set",
          "help": "",
          "hidden": true,
          "kind": 4,
          "name": "__biometrics_storage_set",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__biometrics_storage_get",
          "argCount": 2,
          "args": [
            1,
            2
          ],
          "documentation": "@param {Pointer} _arg_buffer\n@param {Real} _arg_buffer_length\n@returns {Real}",
          "externalName": "__EXT_NATIVE__biometrics_storage_get",
          "help": "",
          "hidden": true,
          "kind": 4,
          "name": "__biometrics_storage_get",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "biometrics_storage_exists",
          "argCount": 1,
          "args": [
            1
          ],
          "documentation": "@param {String} key\n@returns {Real}",
          "externalName": "__EXT_NATIVE__biometrics_storage_exists",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "biometrics_storage_exists",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "biometrics_storage_delete",
          "argCount": 1,
          "args": [
            1
          ],
          "documentation": "@param {String} key\n@returns {Real}",
          "externalName": "__EXT_NATIVE__biometrics_storage_delete",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "biometrics_storage_delete",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "biometrics_storage_clear",
          "argCount": 0,
          "args": [],
          "documentation": "@returns {Real}",
          "externalName": "__EXT_NATIVE__biometrics_storage_clear",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "biometrics_storage_clear",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__biometrics_storage_keys",
          "argCount": 2,
          "args": [
            1,
            2
          ],
          "documentation": "@param {Pointer} _ret_buffer\n@param {Real} _ret_buffer_length\n@returns {Real}",
          "externalName": "__EXT_NATIVE__biometrics_storage_keys",
          "help": "",
          "hidden": true,
          "kind": 4,
          "name": "__biometrics_storage_keys",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "biometrics_set_service",
          "argCount": 1,
          "args": [
            1
          ],
          "documentation": "@param {String} service\n@returns {Real}",
          "externalName": "__EXT_NATIVE__biometrics_set_service",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "biometrics_set_service",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "biometrics_get_service",
          "argCount": 0,
          "args": [],
          "documentation": "@returns {String}",
          "externalName": "__EXT_NATIVE__biometrics_get_service",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "biometrics_get_service",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 1
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "biometrics_get_last_error_code",
          "argCount": 0,
          "args": [],
          "documentation": "@returns {Real}",
          "externalName": "__EXT_NATIVE__biometrics_get_last_error_code",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "biometrics_get_last_error_code",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "biometrics_get_last_error",
          "argCount": 0,
          "args": [],
          "documentation": "@returns {String}",
          "externalName": "__EXT_NATIVE__biometrics_get_last_error",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "biometrics_get_last_error",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 1
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "biometrics_get_version",
          "argCount": 0,
          "args": [],
          "documentation": "@returns {String}",
          "externalName": "__EXT_NATIVE__biometrics_get_version",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "biometrics_get_version",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 1
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "biometrics_shutdown",
          "argCount": 0,
          "args": [],
          "documentation": "@returns {Real}",
          "externalName": "__EXT_NATIVE__biometrics_shutdown",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "biometrics_shutdown",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__GMBiometrics_invocation_handler",
          "argCount": 2,
          "args": [
            1,
            2
          ],
          "documentation": "@param {Pointer} _buffer_ptr\n@param {Real} _buffer_size",
          "externalName": "__EXT_NATIVE__GMBiometrics_invocation_handler",
          "help": "",
          "hidden": true,
          "kind": 4,
          "name": "__GMBiometrics_invocation_handler",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        }
      ],
      "init": "",
      "kind": 4,
      "name": "",
      "origname": "",
      "ProxyFiles": [
        {
          "$GMProxyFile": "",
          "%Name": "GMBiometrics.dll",
          "name": "GMBiometrics.dll",
          "resourceType": "GMProxyFile",
          "resourceVersion": "2.0",
          "TargetMask": 6
        },
        {
          "$GMProxyFile": "",
          "%Name": "libGMBiometrics.dylib",
          "name": "libGMBiometrics.dylib",
          "resourceType": "GMProxyFile",
          "resourceVersion": "2.0",
          "TargetMask": 1
        },
        {
          "$GMProxyFile": "",
          "%Name": "libGMBiometrics.so",
          "name": "libGMBiometrics.so",
          "resourceType": "GMProxyFile",
          "resourceVersion": "2.0",
          "TargetMask": 7
        },
        {
          "$GMProxyFile": "",
          "%Name": "GMBiometrics.js",
          "name": "GMBiometrics.js",
          "resourceType": "GMProxyFile",
          "resourceVersion": "2.0",
          "TargetMask": 5
        }
      ],
      "resourceType": "GMExtensionFile",
      "resourceVersion": "2.0",
      "uncompress": false,
      "usesRunnerInterface": false
    }
  ],
  "gradleinject": null,
  "hasConvertedCodeInjection": true,
  "helpfile": "",
  "HTML5CodeInjection": "",
  "html5Props": false,
  "IncludedResources": [],
  "installdir": "",
  "iosCocoaPodDependencies": "",
  "iosCocoaPods": "",
  "ioscodeinjection": "<YYIosPlist>\r\n<key>NSFaceIDUsageDescription</key>\r\n<string>${YYEXTOPT_GMBiometrics_FaceIDUsageDescription}</string>\r\n</YYIosPlist>\r\n",
  "iosdelegatename": "",
  "iosplistinject": "",
  "iosProps": true,
  "iosSystemFrameworkEntries": [
    {
      "$GMExtensionFrameworkEntry": "",
      "%Name": "LocalAuthentication.framework",
      "embed": 0,
      "name": "LocalAuthentication.framework",
      "resourceType": "GMExtensionFrameworkEntry",
      "resourceVersion": "2.0",
      "weakReference": false
    },
    {
      "$GMExtensionFrameworkEntry": "",
      "%Name": "Security.framework",
      "embed": 0,
      "name": "Security.framework",
      "resourceType": "GMExtensionFrameworkEntry",
      "resourceVersion": "2.0",
      "weakReference": false
    }
  ],
  "iosThirdPartyFrameworkEntries": [
    {
      "$GMExtensionFrameworkEntry": "",
      "%Name": "GMBiometrics.xcframework",
      "embed": 0,
      "name": "GMBiometrics.xcframework",
      "resourceType": "GMExtensionFrameworkEntry",
      "resourceVersion": "2.0",
      "weakReference": false
    }
  ],
  "license": "MIT",
  "maccompilerflags": "",
  "maclinkerflags": "-ObjC",
  "macsourcedir": "",
  "name": "GMBiometrics",
  "options": [
    {
      "$GMExtensionOption": "",
      "%Name": "__label_ios",
      "defaultValue": "iOS OPTIONS:",
      "description": "",
      "displayName": "",
      "exportToINI": false,
      "extensionId": null,
      "guid": "fdaa7e01-e899-4052-8ff2-45a8be75437c",
      "hidden": false,
      "listItems": [],
      "name": "__label_ios",
      "optType": 5,
      "resourceType": "GMExtensionOption",
      "resourceVersion": "2.0"
    },
    {
      "$GMExtensionOption": "",
      "%Name": "FaceIDUsageDescription",
      "defaultValue": "Use Face ID to unlock your saved data.",
      "description": "NSFaceIDUsageDescription in Info.plist: why the game uses Face ID. iOS shows it the first time and kills the app on a Face ID prompt without it.",
      "displayName": "Face ID usage description",
      "exportToINI": false,
      "extensionId": null,
      "guid": "efc62dad-35d4-4ba7-a506-ff6b76c0e0f9",
      "hidden": false,
      "listItems": [],
      "name": "FaceIDUsageDescription",
      "optType": 2,
      "resourceType": "GMExtensionOption",
      "resourceVersion": "2.0"
    }
  ],
  "optionsFile": "options.json",
  "packageId": "",
  "parent": {
    "name": "GMBiometrics",
    "path": "folders/GMBiometrics.yy"
  },
  "productId": "",
  "resourceType": "GMExtension",
  "resourceVersion": "2.0",
  "sourcedir": "",
  "supportedTargets": -1,
  "tvosclassname": null,
  "tvosCocoaPodDependencies": "",
  "tvosCocoaPods": "",
  "tvoscodeinjection": "",
  "tvosdelegatename": null,
  "tvosmaccompilerflags": "",
  "tvosmaclinkerflags": "",
  "tvosplistinject": null,
  "tvosProps": false,
  "tvosSystemFrameworkEntries": [],
  "tvosThirdPartyFrameworkEntries": []
}
