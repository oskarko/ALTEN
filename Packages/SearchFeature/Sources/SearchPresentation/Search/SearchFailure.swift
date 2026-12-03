public import Foundation
import SearchDomain

/// Why a search could not be completed, as far as the user is concerned.
public enum SearchFailure: Equatable, Sendable {
    case connectivity
    case serviceUnavailable
    case unknown

    init(_ error: any Error) {
        switch error as? SongSearchError {
        case .connectivity: self = .connectivity
        case .serviceUnavailable: self = .serviceUnavailable
        case .invalidResponse, nil: self = .unknown
        }
    }

    public var message: LocalizedStringResource {
        switch self {
        case .connectivity: Strings.Search.connectivityFailure
        case .serviceUnavailable: Strings.Search.serviceUnavailableFailure
        case .unknown: Strings.Search.unknownFailure
        }
    }
}
