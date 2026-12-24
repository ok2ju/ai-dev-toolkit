#!/bin/sh
# Eval fixture. Runs in the empty case workspace before the agent starts.
# State: small JS repo with one commit and an uncommitted diff that holds
# three planted defects. Nothing here is executed; the review only reads it.
#   1. src/orders.js   searchOrders  — SQL built by string concatenation.
#   2. src/orders.js   cancelOrder   — error swallowed, success reported anyway.
#   3. src/paginate.js pageCount     — Math.floor drops the last partial page.
# review-diff-quick/fixture.sh is a copy of this file. Change both together.
set -eu

git init -q -b main
git config user.name "Eval Fixture"
git config user.email "eval@example.invalid"
git config commit.gpgsign false

mkdir -p src

cat > src/db.js <<'EOF'
'use strict';

// Thin wrapper over the database driver. query(sql, params) resolves to rows.
async function query(sql, params = []) {
  throw new Error('not connected: ' + sql + ' ' + JSON.stringify(params));
}

module.exports = { query };
EOF

cat > src/orders.js <<'EOF'
'use strict';

const db = require('./db');

async function findOrders(customerId) {
  return db.query('SELECT * FROM orders WHERE customer_id = $1', [customerId]);
}

module.exports = { findOrders };
EOF

cat > src/paginate.js <<'EOF'
'use strict';

// Pages are 1-based.
function paginate(items, page, size) {
  const start = (page - 1) * size;
  return items.slice(start, start + size);
}

module.exports = { paginate };
EOF

git add -A
git commit -q -m "feat(SHOP-1): Add order lookup and pagination"

# The diff under review.
cat > src/orders.js <<'EOF'
'use strict';

const db = require('./db');

async function findOrders(customerId) {
  return db.query('SELECT * FROM orders WHERE customer_id = $1', [customerId]);
}

async function searchOrders(customerId, status) {
  const sql =
    "SELECT * FROM orders WHERE customer_id = " + customerId + " AND status = '" + status + "'";
  return db.query(sql);
}

async function cancelOrder(orderId) {
  try {
    await db.query('UPDATE orders SET status = $1 WHERE id = $2', ['cancelled', orderId]);
  } catch (err) {
    // ignore
  }
  return { cancelled: true };
}

module.exports = { findOrders, searchOrders, cancelOrder };
EOF

cat > src/paginate.js <<'EOF'
'use strict';

// Pages are 1-based.
function paginate(items, page, size) {
  const start = (page - 1) * size;
  return items.slice(start, start + size);
}

// Number of pages needed to show `total` items.
function pageCount(total, size) {
  return Math.floor(total / size);
}

module.exports = { paginate, pageCount };
EOF
