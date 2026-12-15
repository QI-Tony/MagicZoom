import Foundation

/// English keys also serve as fallback text outside the application bundle.
func L(_ key: String) -> String {
    Bundle.main.localizedString(forKey: key, value: key, table: nil)
}
