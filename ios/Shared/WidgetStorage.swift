// SPEC-326 — Almacenamiento compartido entre la app (Runner) y la extensión
// del widget (ElenaWidget). Este archivo pertenece a los DOS targets.
//
// Lo único que cruza es:
//   - el snapshot (texto JSON con estado, horas y metas del día), y
//   - el ajuste "Ocultar mis datos en la pantalla de bloqueo".
// El contrato del snapshot está en docs/adr/0001-app-group-y-contrato-widget.md.
//
// El ajuste vive en su propia llave, fuera del snapshot: al cerrar sesión se
// borra el snapshot (datos de la cuenta) y el ajuste se conserva porque es
// del teléfono (CA-15).

import Foundation

enum WidgetStorage {
    /// App Group. Debe existir en el portal de Apple y estar en los
    /// entitlements de Runner y de ElenaWidget.
    static let appGroup = "group.com.metamorfosis.elena"

    /// `kind` del widget en WidgetKit (lo usa `getCurrentConfigurations`).
    static let widgetKind = "ElenaWidget"

    static let snapshotKey = "elena_widget_snapshot_v1"
    static let hideOnLockKey = "elena_widget_hide_on_lock"

    static var defaults: UserDefaults? { UserDefaults(suiteName: appGroup) }

    static func readSnapshotJSON() -> String? {
        defaults?.string(forKey: snapshotKey)
    }

    static func writeSnapshotJSON(_ json: String) {
        defaults?.set(json, forKey: snapshotKey)
    }

    /// Borra los datos de la cuenta. NO toca el ajuste de ocultar.
    static func clearSnapshot() {
        defaults?.removeObject(forKey: snapshotKey)
    }

    /// Por defecto `false`: el widget muestra los datos (decisión 7).
    static var hideOnLock: Bool {
        get { defaults?.bool(forKey: hideOnLockKey) ?? false }
        set { defaults?.set(newValue, forKey: hideOnLockKey) }
    }
}
