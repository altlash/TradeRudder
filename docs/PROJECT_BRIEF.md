# TradeRudder: project brief

Status: draft. Items marked *(proposed)* are starting points, not decisions.

## Purpose
1. Run your own rule-based strategies against your own brokerage accounts.
2. See and control everything from a web dashboard.
3. Serve as a Java and React testbed for an agentic development toolkit.

## Not in the first version
Hosted or multi-user service, AI stock picking, options, margin, short selling, intraday or high-frequency trading, mobile app.

## Features
**Strategies**
- Created from versioned config files built from blocks: universe, signals, ranking, position sizing, exits, schedule.
- A Java plugin interface for what the blocks cannot express.
- Only simple generic examples live in this repo. Personal strategies load from a folder outside it.
- A visual builder comes later.

**Configuration per sleeve:** broker and account, allocation, min and max order size, max positions, allowed assets, mode (dry run, paper, live).

**Account guardrails:** settled cash, daily loss limit, duplicate-order protection, kill switch.

**Dashboard (React)**
- Cash (settled and unsettled), positions, open orders including pending sells, fills.
- Turn strategies on and off.
- Manual trades, booked to a "Manual" sleeve.

## Design
Modules *(proposed)*: `domain`, `strategy`, `guardrails`, `execution`, `ledger`, `broker-api`, `broker-alpaca`, `marketdata`, `backtest`, `web`, and `frontend/`.

- Strategies are pure functions: market data and sleeve state in, intended orders out.
- Each broker adapter declares its capabilities (assets, fractional shares, order types, time in force).
- Backtest, dry run, paper and live use the same strategy code.

## Behavior to get right
- **Turning a strategy off** *(proposed default)*: no new buys, exits still managed. Other choices: freeze, or sell all.
- **Manual sale of a strategy's position:** update that sleeve so it never sells shares it no longer holds.
- **Order lifecycle:** submit, then reconcile later fills, partials, rejects and cancels. Map broker statuses explicitly and test each.
- **Restarts:** all state can be rebuilt from the database and the broker.
- **Shared symbol across sleeves:** attribute by client order id; check wash sales across sleeves.

## Security
- Login required from the first version that can place an order; bind to localhost by default.
- Credentials come from environment variables or a secrets store, never the database in plain text, the repo or logs.
- Live mode needs a deliberate configuration change plus confirmation in the UI.

## Phases *(proposed)*
1. Domain, ledger, guardrails, fake broker.
2. Alpaca adapter (paper), reconciliation.
3. Strategy format and engine; prove it can express trend, momentum and mean-reversion rules.
4. Parity check against the existing reference engine.
5. Backtester.
6. Dashboard: read-only, then toggles, then manual trades.
7. Second broker (Tradier or IBKR) to test the adapter design.

## Open questions
- License: MIT or AGPL.
- Market data source, separate from the broker or not.
- Runs on your own machine only, or also a small server?
- How does the scheduler behave when the machine is asleep at run time?

## Before going public
- Secret scan of the full history; license; README stating it is not financial advice.
- Name check: domain, GitHub, app stores, USPTO.
- A securities lawyer's view before any hosted service or stock picking.
