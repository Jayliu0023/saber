import Flutter
import UIKit
import workmanager_apple

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  /// Registers all pubspec-referenced Flutter plugins in the given registry
  static func registerPlugins(with registry: FlutterPluginRegistry) {
    GeneratedPluginRegistrant.register(with: registry)
  }

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    WorkmanagerPlugin.setPluginRegistrantCallback { registry in
      // The following code will be called upon WorkmanagerPlugin's registration.
      AppDelegate.registerPlugins(with: registry)
    }

    // At least 12 hours between background fetches
    UIApplication.shared.setMinimumBackgroundFetchInterval(TimeInterval(12 * 60 * 60))

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    AppDelegate.registerPlugins(with: engineBridge.pluginRegistry)
  }
}

@objc(SaberViewController)
final class SaberViewController: FlutterViewController {
  private let pencil = PencilDoubleTapHandler()

  override func viewDidLoad() {
    super.viewDidLoad()
    let channel = FlutterEventChannel(
      name: "com.adilhanney.saber/pencil_double_tap", binaryMessenger: binaryMessenger
    )
    channel.setStreamHandler(pencil)
    view.addInteraction(pencil.interaction)
  }
}

private final class PencilDoubleTapHandler: NSObject, FlutterStreamHandler,
  UIPencilInteractionDelegate
{
  let interaction = UIPencilInteraction()
  private var send: FlutterEventSink?

  override init() {
    super.init()
    interaction.delegate = self
    interaction.isEnabled = false
  }

  func onListen(
    withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink
  ) -> FlutterError? {
    send = events
    interaction.isEnabled = true
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    interaction.isEnabled = false
    send = nil
    return nil
  }

  @available(iOS 17.5, *)
  func pencilInteraction(
    _ interaction: UIPencilInteraction, didReceiveTap tap: UIPencilInteraction.Tap
  ) {
    handleDoubleTap()
  }

  func pencilInteractionDidTap(_ interaction: UIPencilInteraction) {
    handleDoubleTap()
  }

  private func handleDoubleTap() {
    switch UIPencilInteraction.preferredTapAction {
    case .switchEraser: send?("switchEraser")
    case .switchPrevious: send?("switchPrevious")
    default: break
    }
  }
}
