Title: Add sprint-points allocator and nested todo engine

Overview
- Introduces two standalone Clarity contracts with no cross-contract calls or traits.
- Focuses on simple, auditable state and admin/user controls.

What’s included
- contracts/yak-shave-budget-allocator.clar: admin-managed sprint point allocations with task lifecycle controls.
- contracts/todo-list-nesting-engine.clar: nested todos with acyclicity via parent<child rule, ownership, and done flags.
- Updated package.json with a clarinet check script.

Why
- Provide minimal examples that demonstrate typical patterns: admin gating, maps, safe updates, and simple invariants.

How to validate
- Run: clarinet check
- Expected: all contracts check successfully.

Notes
- No traits or cross-contract calls used.
- Keep branches clean: contracts live on development; initialization and docs on main.