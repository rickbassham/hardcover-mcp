//! Book catalog tool router: books, editions, authors, series, trending.

use rmcp::tool_router;

use crate::server::HardcoverServer;

#[tool_router(router = books_router, vis = "pub")]
impl HardcoverServer {}
