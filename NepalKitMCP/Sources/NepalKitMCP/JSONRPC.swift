// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel

/// The JSON-RPC 2.0 messages the server reads and writes, one per line.
enum JSONRPC {
    /// A request id, which MCP allows to be an integer or a string.
    enum RequestID: Codable, Equatable, Sendable {
        case number(Int)
        case string(String)

        /// Nil for anything but a string or a whole number.
        init?(_ value: JSONValue) {
            switch value {
            case .string(let text):
                self = .string(text)
            case .number(let number) where number.rounded() == number && abs(number) < 0x1p53:
                self = .number(Int(number))
            default:
                return nil
            }
        }

        init(from decoder: any Decoder) throws {
            let container = try decoder.singleValueContainer()
            if let value = try? container.decode(Int.self) {
                self = .number(value)
            } else {
                self = .string(try container.decode(String.self))
            }
        }

        func encode(to encoder: any Encoder) throws {
            var container = encoder.singleValueContainer()
            switch self {
            case .number(let value): try container.encode(value)
            case .string(let value): try container.encode(value)
            }
        }
    }

    /// A message that is JSON but not a valid request. `id` is the id to
    /// answer, or nil when it could not be read.
    struct InvalidRequest: Error {
        let id: RequestID?
    }

    /// A request, or a notification when `id` is nil.
    struct Request {
        let id: RequestID?
        let method: String
        let params: JSONValue?

        init(_ message: JSONValue) throws(InvalidRequest) {
            guard case .object(let object) = message else {
                throw InvalidRequest(id: nil)
            }
            let id = object["id"].flatMap(RequestID.init)
            guard object["id"] == nil || id != nil, let method = object["method"]?.string else {
                throw InvalidRequest(id: id)
            }
            self.id = id
            self.method = method
            self.params = object["params"]
        }
    }

    struct ErrorObject: Codable, Equatable {
        static let parseError = ErrorObject(code: -32700, message: "Parse error")
        static let invalidRequest = ErrorObject(code: -32600, message: "Invalid Request")

        let code: Int
        let message: String
    }

    /// A reply. `id` is written as null when the request's id was unreadable.
    struct Response: Encodable {
        let id: RequestID?
        let result: JSONValue?
        let error: ErrorObject?

        init(id: RequestID, result: JSONValue) {
            self.id = id
            self.result = result
            self.error = nil
        }

        init(id: RequestID?, error: ErrorObject) {
            self.id = id
            self.result = nil
            self.error = error
        }

        func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: ResponseKey.self)
            try container.encode("2.0", forKey: .jsonrpc)
            try container.encode(id, forKey: .id)
            try container.encodeIfPresent(result, forKey: .result)
            try container.encodeIfPresent(error, forKey: .error)
        }
    }
}
