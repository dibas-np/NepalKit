// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel

enum JSONRPC {
    enum RequestID: Codable, Equatable, Sendable {
        case number(Int)
        case string(String)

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

    struct InvalidRequest: Error {
        let id: RequestID?
    }

    struct Request {
        let id: RequestID
        let method: String
        let params: JSONValue?
    }

    enum Message {
        case request(Request)
        case notification

        init(_ message: JSONValue) throws(InvalidRequest) {
            guard case .object(let object) = message else {
                throw InvalidRequest(id: nil)
            }
            let id = object["id"].flatMap(RequestID.init)
            guard object["id"] == nil || id != nil, let method = object["method"]?.string else {
                throw InvalidRequest(id: id)
            }
            guard let id else {
                self = .notification
                return
            }
            self = .request(Request(id: id, method: method, params: object["params"]))
        }
    }

    struct ErrorObject: Codable, Equatable {
        static let parseError = ErrorObject(code: -32700, message: "Parse error")
        static let invalidRequest = ErrorObject(code: -32600, message: "Invalid Request")

        let code: Int
        let message: String
    }

    /// A reply. `encode(to:)` writes `id` as null when the request's id can't be read.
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
