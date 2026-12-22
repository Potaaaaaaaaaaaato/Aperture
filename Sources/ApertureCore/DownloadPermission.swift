import Foundation

public enum DownloadPermission: Error, LocalizedError {
    case denied
    public var errorDescription: String? {
        "Le serveur n’autorise pas les téléchargements pour votre compte. Veuillez contacter l’administrateur du serveur pour les activer."
    }
}
