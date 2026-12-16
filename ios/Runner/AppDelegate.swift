
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {

    private let CHANNEL = "get_battery"

    override func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        return super.application(
            application,
            didFinishLaunchingWithOptions: launchOptions
        )
    }

    func didInitializeImplicitFlutterEngine(
        _ engineBridge: FlutterImplicitEngineBridge
    ) {
        GeneratedPluginRegistrant.register(
            with: engineBridge.pluginRegistry
        )

        let channel = FlutterMethodChannel(
            name: CHANNEL,
            binaryMessenger: engineBridge.applicationRegistrar.messenger()
        )

        channel.setMethodCallHandler { call, result in

            if call.method == "getBatteryLevel" {

                UIDevice.current.isBatteryMonitoringEnabled = true

                let level = UIDevice.current.batteryLevel

                if level >= 0 {
                    result(Int(level * 100))
                } else {
                    result(
                        FlutterError(
                            code: "UNAVAILABLE",
                            message: "Battery level unavailable",
                            details: nil
                        )
                    )
                }

            } else {
                result(FlutterMethodNotImplemented)
            }
        }
    }
}
