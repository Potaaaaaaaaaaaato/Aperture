// Découverte automatique retirée sur toutes les plateformes.
// Code conservé désactivé ; aucune requête UDP n’est compilée.
#if false
import Foundation
#if canImport(Darwin)
import Darwin

public struct DiscoveredServer: Identifiable, Sendable, Equatable {
    public let name: String
    public let address: ServerAddress
    public var id: String { address.url.absoluteString }
    public static func parse(_ data: Data) -> DiscoveredServer? {
        struct Reply: Decodable { let Address: String; let Name: String? }
        guard data.count <= 16_384, let reply = try? JSONDecoder().decode(Reply.self, from: data),
              let address = try? ServerAddress(reply.Address) else { return nil }
        return DiscoveredServer(name: reply.Name.flatMap { $0.isEmpty ? nil : $0 } ?? address.url.host ?? "Jellyfin", address: address)
    }
}

public enum LocalServerDiscovery {
    public static func search(found: @escaping @Sendable (DiscoveredServer) -> Void) async throws {
        let fd = socket(AF_INET, SOCK_DGRAM, IPPROTO_UDP)
        guard fd >= 0 else { throw POSIXError(.ENETDOWN) }
        defer { Darwin.close(fd) }
        var enabled: Int32 = 1
        guard setsockopt(fd, SOL_SOCKET, SO_BROADCAST, &enabled, socklen_t(MemoryLayout<Int32>.size)) == 0,
              fcntl(fd, F_SETFL, O_NONBLOCK) == 0 else { throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO) }
        var local = sockaddr_in()
        local.sin_len = UInt8(MemoryLayout<sockaddr_in>.size); local.sin_family = sa_family_t(AF_INET)
        let bound = withUnsafePointer(to: &local) {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { Darwin.bind(fd, $0, socklen_t(MemoryLayout<sockaddr_in>.size)) }
        }
        guard bound == 0 else { throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO) }
        var target = sockaddr_in()
        target.sin_len = UInt8(MemoryLayout<sockaddr_in>.size); target.sin_family = sa_family_t(AF_INET)
        target.sin_port = UInt16(7359).bigEndian; target.sin_addr.s_addr = INADDR_BROADCAST
        let payload = Array("Who is JellyfinServer?".utf8)
        var seen = Set<String>()
        for tick in 0..<80 {
            try Task.checkCancellation()
            if tick % 20 == 0 {
                let sent = payload.withUnsafeBytes { bytes in
                    withUnsafePointer(to: &target) { pointer in
                        pointer.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                            sendto(fd, bytes.baseAddress, bytes.count, 0, $0, socklen_t(MemoryLayout<sockaddr_in>.size))
                        }
                    }
                }
                guard sent >= 0 else { throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO) }
            }
            for _ in 0..<128 {
                var buffer = [UInt8](repeating: 0, count: 16_385)
                let count = recv(fd, &buffer, buffer.count, 0)
                if count < 0 {
                    guard errno == EAGAIN || errno == EWOULDBLOCK else { throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO) }
                    break
                }
                if let server = DiscoveredServer.parse(Data(buffer.prefix(count))), seen.insert(server.id).inserted { found(server) }
            }
            try await Task.sleep(nanoseconds: 100_000_000)
        }
    }
}
#endif
#endif
