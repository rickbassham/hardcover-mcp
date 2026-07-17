//! MCP tool implementations, grouped by domain into router modules.

pub mod books;
pub mod library;
pub mod profile;
pub mod search;

use rmcp::{model::CallToolResult, model::ContentBlock, ErrorData as McpError};

use crate::client::ClientError;

/// Return a successful tool result carrying compact JSON as text content.
pub fn ok_json(value: &serde_json::Value) -> Result<CallToolResult, McpError> {
    let text = serde_json::to_string(value).map_err(|e| {
        McpError::internal_error(format!("failed to serialize result: {}", e), None)
    })?;
    Ok(CallToolResult::success(vec![ContentBlock::text(text)]))
}

/// Return an expected-failure tool result whose message the model can read.
pub fn tool_err(msg: impl Into<String>) -> Result<CallToolResult, McpError> {
    Ok(CallToolResult::error(vec![ContentBlock::text(msg.into())]))
}

/// Uniformly surface a [`ClientError`] to the model as a readable tool error.
pub fn client_err(err: ClientError) -> Result<CallToolResult, McpError> {
    tool_err(err.to_string())
}
