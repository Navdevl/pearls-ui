import Combine
import Dispatch
import Foundation

#if canImport(Darwin)
import Darwin
#endif

enum FileWatcherError: LocalizedError {
    case unableToOpenFile(String)

    var errorDescription: String? {
        switch self {
        case .unableToOpenFile(let path):
            return "Unable to watch file at path: \(path)"
        }
    }
}

enum FileWatcher {
    static func watch(fileURL: URL, onChange: @escaping () -> Void) throws -> Cancellable {
        let fd = open(fileURL.path, O_EVTONLY)
        guard fd >= 0 else {
            throw FileWatcherError.unableToOpenFile(fileURL.path)
        }

        let queue = DispatchQueue(label: "com.naveen.pearlsui.filewatcher", qos: .utility)
        let source = DispatchSource.makeFileSystemObjectSource(
            fileDescriptor: fd,
            eventMask: [.write, .rename, .delete, .extend, .attrib],
            queue: queue
        )

        source.setEventHandler(handler: onChange)
        source.setCancelHandler {
            close(fd)
        }
        source.resume()

        return AnyCancellable {
            source.cancel()
        }
    }
}
