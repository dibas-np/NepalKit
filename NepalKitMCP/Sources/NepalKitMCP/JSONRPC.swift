// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel

/// The JSON-RPC 2.0 messages the server reads and writes, one per line.
enum JSONRPC {
    /// A request id, which MCP allows to be an integer or a string.
    enum RequestID: Codable, Equatable, Sendable {
        case number(Int)
        case string(String)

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

    /// A request, or a notification when `id` is nil.
    struct Request: Decodable {
        let id: RequestID?
        let method: String
        let params: JSONValue?
    }

    struct ErrorObject: Codable, Equatable {
        let code: Int
        let message: String
    }

    struct Response: Encodable {
        let jsonrpc = "2.0"
        let id: RequestID
        let result: JSONValue?
        let error: ErrorObject?

        init(id: RequestID, result: JSONValue) {
            self.id = id
            self.result = result
            self.error = nil
        }

        init(id: RequestID, error: ErrorObject) {
            self.id = id
            self.result = nil
            self.error = error
        }
    }
}
