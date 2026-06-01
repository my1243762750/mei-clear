import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    let controller : FlutterViewController = window?.rootViewController as! FlutterViewController
    
    // 1. MethodChannel
    let methodChannel = FlutterMethodChannel(name: "com.example.flutter_ai/method",
                                              binaryMessenger: controller.binaryMessenger)
    methodChannel.setMethodCallHandler({
      (call: FlutterMethodCall, result: @escaping FlutterResult) -> Void in
      if call.method == "getSystemVersion" {
        result("iOS " + UIDevice.current.systemVersion)
      } else if call.method == "getDeviceInfo" {
        result(UIDevice.current.model + " " + UIDevice.current.name)
      } else {
        result(FlutterMethodNotImplemented)
      }
    })
    
    // 2. EventChannel
    let eventChannel = FlutterEventChannel(name: "com.example.flutter_ai/event",
                                            binaryMessenger: controller.binaryMessenger)
    eventChannel.setStreamHandler(RandomStreamHandler())
    
    // 3. BasicMessageChannel
    let messageChannel = FlutterBasicMessageChannel(name: "com.example.flutter_ai/message",
                                                     binaryMessenger: controller.binaryMessenger,
                                                     codec: FlutterStringCodec.sharedInstance())
    messageChannel.setMessageHandler({
      (message: Any?, reply: FlutterReply) -> Void in
      if let msg = message as? String {
        let processed = "原生收到: \"\(msg)\"，并反转为: \"\(String(msg.reversed()))\""
        reply(processed)
      }
    })
    
    // 4. PlatformView
    let factory = NativeViewFactory(messenger: controller.binaryMessenger)
    self.registrar(forPlugin: "NativeView")?.register(factory, withId: "com.example.flutter_ai/native_view")

    GeneratedPluginRegistrant.register(with: self)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}

class RandomStreamHandler: NSObject, FlutterStreamHandler {
    private var timer: Timer?
    private var count = 0
    
    func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { _ in
            self.count += 1
            events(Double(self.count % 100) / 100.0)
        }
        return nil
    }
    
    func onCancel(withArguments arguments: Any?) -> FlutterError? {
        timer?.invalidate()
        timer = nil
        return nil
    }
}
