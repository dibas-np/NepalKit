// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel

/// The keys of a `JSONRPC.Response`, kept top-level for SwiftLint's nesting rule.
enum ResponseKey: String, CodingKey {
    case jsonrpc, id, result, error
}
