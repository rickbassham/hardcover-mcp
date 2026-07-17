//! Search tool router: Typesense-backed search across Hardcover content.

use rmcp::tool_router;

use crate::server::HardcoverServer;

#[tool_router(router = search_router, vis = "pub")]
impl HardcoverServer {}
