// SPEC-326 — Canal con Dart para el widget del iPhone:
// `com.metamorfosis.elena/home_widget`. Escribe el snapshot en el App Group,
// pide redibujar a WidgetKit, informa qué widgets de Elena hay puestos y
// guarda el ajuste "Ocultar mis datos en la pantalla de bloqueo".
//
// Tocar el widget abre `elena://hoy?src=widget&kind=…`: iOS entrega la URL a
// Flutter y la atiende el redirect del router (`parseWidgetOpen` en lib/src/features/home_widget/domain).
//
// NO tiene relación con la Live Activity (SPEC-235): ese canal
// sigue sin registrarse (CA-24).

import Flutter
import Foundation
import WidgetKit

final class HomeWidgetChannel {
    static let channelName = "com.metamorfosis.elena/home_widget"

    func attach(messenger: FlutterBinaryMessenger) {
        let channel = FlutterMethodChannel(name: Self.channelName, binaryMessenger: messenger)
        channel.setMethodCallHandler { [weak self] call, result in
            self?.handle(call, result: result)
        }
    }

    private func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        case "supportsWidgets":
            if #available(iOS 16.0, *) { result(true) } else { result(false) }

        case "write":
            guard let args = call.arguments as? [String: Any], let json = args["json"] as? String
            else {
                result(FlutterError(code: "bad_args", message: "Falta json", details: nil))
                return
            }
            WidgetStorage.writeSnapshotJSON(json)
            result(nil)

        case "clear":
            // Borra los datos de la cuenta. El ajuste de ocultar se conserva.
            WidgetStorage.clearSnapshot()
            result(nil)

        case "reload":
            if #available(iOS 14.0, *) { WidgetCenter.shared.reloadAllTimelines() }
            result(nil)

        case "installedFamilies":
            installedFamilies(result: result)

        case "getHideOnLock":
            result(WidgetStorage.hideOnLock)

        case "setHideOnLock":
            let value = (call.arguments as? [String: Any])?["value"] as? Bool ?? false
            WidgetStorage.hideOnLock = value
            if #available(iOS 14.0, *) { WidgetCenter.shared.reloadAllTimelines() }
            result(nil)

        default:
            result(FlutterMethodNotImplemented)
        }
    }

    /// Familias de los widgets de Elena puestos: `accessoryRectangular`,
    /// `accessoryCircular`, `systemSmall` y `systemMedium`. Dart las traduce a
    /// `lock_rect`, `lock_circular`, `home_small` y `home_medium`.
    private func installedFamilies(result: @escaping FlutterResult) {
        guard #available(iOS 16.0, *) else {
            result([String]())
            return
        }
        WidgetCenter.shared.getCurrentConfigurations { outcome in
            DispatchQueue.main.async {
                switch outcome {
                case .failure(let error):
                    result(FlutterError(code: "widget_center", message: error.localizedDescription, details: nil))
                case .success(let infos):
                    let names: [String] = infos
                        .filter { $0.kind == WidgetStorage.widgetKind }
                        .compactMap { info in
                            switch info.family {
                            case .accessoryRectangular: return "accessoryRectangular"
                            case .accessoryCircular: return "accessoryCircular"
                            case .systemSmall: return "systemSmall"
                            case .systemMedium: return "systemMedium"
                            default: return nil
                            }
                        }
                    result(names)
                }
            }
        }
    }
}
