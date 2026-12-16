# QuickDeal Electronics — Part A (Salesforce A1–A12) Written Submission Notes

---

## 1. A1 — Cascade-Delete & Lookup Rationale Note (5 lines)

Both `Order__c` (primary) and `Product__c` (secondary) are Master-Detail parents of `Order_Item__c`, so deleting an `Order__c` automatically cascade-deletes all its child `Order_Item__c` records.
Similarly, deleting a `Product__c` cascade-deletes its related `Order_Item__c` junction records, so product deletions should be restricted or deactivated via `Active__c` once order history exists.
`Order__c.Account__c` is configured as a `Lookup(Account)` rather than Master-Detail to preserve independent lifecycles and prevent accidental cascade deletion of order history if an Account is removed.
A Lookup relationship also avoids inheriting `Account` sharing and ownership, allowing `Order__c` to enforce its own `Private` OWD, role hierarchy, and criteria-based sharing rules in A4.
Additionally, decoupling `Order__c` from `Account` prevents parent-record roll-up locking across unrelated Account updates when orders are saved or shipped in bulk.

---

## 2. A6 — Legacy Automation Migration Note (7 lines)

Salesforce ended creation of new Workflow Rules and Process Builder processes and formally ended support for both tools on **31 December 2025**, while existing active rules continue running and remain viewable and editable temporarily.
To rebuild the legacy `Order Shipped` Workflow Rule (`Status__c = "Shipped"`), create an After-Save **Record-Triggered Flow** on `Order__c` configured to run only when a record is updated to meet the entry criteria.
Inside that Flow, add an **Update Records** element on the triggering `$Record` to set `Shipped_Date__c = TODAY()` and invoke a **Send Email** action (or Email Alert) to notify the customer.
For a legacy Process Builder process with a scheduled action (such as a post-shipment follow-up), add a **Scheduled Path** on the same After-Save Record-Triggered Flow using the required time offset from the trigger or `Order_Date__c`.
Consolidating both into a single Record-Triggered Flow eliminates legacy rule evaluation overhead and manages immediate field updates, email notifications, and asynchronous paths in one place.
Salesforce provides the **`Migrate to Flow`** tool in Setup to convert eligible Workflow Rules and Process Builder processes into Record-Triggered Flows automatically.
Use `Migrate to Flow` for single-trigger, criteria-based rules without unsupported cross-object formulas or complex loops, then thoroughly test the generated Flow in a sandbox and deactivate the legacy automation.

---

## 3. A9 — GraphQL API Selection Comment (3 lines)

Choose Salesforce **GraphQL API** over SOQL or SOSL when a client needs composite data spanning parent-child and unrelated objects in a single HTTP round-trip.
GraphQL lets the client control exact field selection and cursor-based pagination, eliminating over-fetching and avoiding multiple chained SOQL queries or custom Apex REST endpoints.
In Lightning Web Components and Salesforce Mobile offline experiences, `lightning/uiGraphQLApi` enables declarative, LDS-cached queries with schema typing without writing custom Apex controllers.

---

## 4. A12 — Deployment Tools Comparison (6 lines)

**Change Sets** are point-and-click, org-to-org UI deployments restricted to directly connected sandboxes and production, offering no Git version control, diffing, or automated CI/CD checks.
**VS Code with Salesforce CLI (`sf`)** enables source-driven SFDX metadata development backed by Git, supporting repeatable, scriptable `sf project deploy start` deployments across any org, including independent playgrounds.
However, raw CLI workflows require teams to manage `manifest/package.xml` scoping, org-specific user sanitization, merge conflict handling, and CI scripts manually.
**Copado** is an enterprise Salesforce DevOps platform built on Git-backed pipelines that links metadata changes to **user stories** and automates **promotions** across environments.
It adds declarative conflict resolution, Apex test and static-analysis quality gates, back-promotions, and compliance audit trails designed for multi-developer release teams.
For QuickDeal, VS Code and `sf` CLI with Git provide full source control and cross-org deployment without requiring enterprise Copado licensing.

---

## 5. A12 — AI-Assisted Development (ADLC) Log

> **Environment Note (`DEC-004`)**: `QuickDeal Primary` (`00DdL00001BDyxB`) is a standard Trailhead Playground where **`Agentforce for Admins`** is not provisioned (`Learn More` shown in Setup). All AI-assisted tasks below were executed or planned using approved developer AI tools (`Claude Code` / `Antigravity Multi-Agent Team`), with clear distinction between executed steps and items pending org execution/verification.

| # | ADLC Stage | Status | AI Tool | Context & Constraints | Prompt Summary & Expected Output | Human / Peer Review & Corrections |
|---|---|---|---|---|---|---|
| 1 | **Plan** | **Executed** | `Antigravity Multi-Agent Team` / `Claude Code` | Inspect `QuickDeal Primary` (`00DdL00001BDyxB`), license caps (`1` `Salesforce` free, `3` `Salesforce Platform` free), missing `Agentforce for Admins`, and `A1`–`A12` dependency sequencing (seed data `ORD-1001`..`ORD-1006` must load before trigger/flow/validation activation). Expected a partitioned plan, license strategy, and decision log. | Analyzed org limits, generated `agent.md`, `decision.md` (`DEC-001`–`DEC-007`), `activity_log.md`, and `SPEC.md` defining two-org topology (`QuickDeal Primary` -> `QuickDeal Target` `00Dd200000vSF05`) and `Salesforce Platform` minimum-access profile baseline (`DEC-004`). | Reviewed license math (`3` new users `Meera`, `Karthik`, `Ravi` exceed `1` remaining `Salesforce` license), approved `Salesforce Platform` baseline profile + permission sets, and enforced seed-load-before-automation sequencing to keep opening stock (`P001=40`..`P006=90`) intact. |
| 2 | **Design** | **Executed** (Data Model & CSV Prep; A4/A5 Design Verified in `SPEC.md`) | `Antigravity Multi-Agent Team` | Design A1 junction model (`Order_Item__c`), A2 Data Loader mappings (`Orders.csv` 6 rows, `OrderItems.csv` 11 rows), and A4 Permission Set Groups (`Sales_Team`, `Sales_Manager_Access`) with no extra local clutter files and exact PDF field/API compliance. | Produced `csv/Accounts.csv`, `csv/Products.csv`, `csv/Orders.csv`, `csv/OrderItems.csv`, and technical specs for A1–A5. | **Corrections applied**: (1) Per `DEC-007`, changed `Order_Item__c.Name` to Auto Number `OI-{0000}` (starting at `1`) so `OrderItems.csv` does not fail `REQUIRED_FIELD_MISSING`; (2) Configured A2 `Order_Item__c` Data Loader **Upsert** matching on `Id` (blank in CSV -> inserts 11 rows) to enable external ID lookups (`Order__r:Order_Ref__c`, `Product__r:Product_Code__c`) via SOAP API; (3) Flattened `Sales_Manager_Access` PSG to `Order_Entry` + `Order_Approver` because Salesforce PSGs cannot nest another PSG (`Sales_Team`). |
| 3 | **Build** | **Executed & Verified** (`QuickDeal Primary`) | `Antigravity Multi-Agent Team` | Build A7 `OrderTrigger` (`after update`), `OrderTriggerHandler.handleShipped`, `InsufficientStockException`, and A11 `OrderSummaryController` + `orderSummary` LWC. Must enforce `<= 2` SOQL and `1` DML per 200 orders, no SOQL/DML in loops, exact error string `Insufficient stock for {Product Name}. Available: {n}, Requested: {n}`, and partial-success safety (`Database.update(..., false)`). | Built bulkified `OrderTriggerHandler` maintaining a `Map<Id, Decimal>` running stock map, guarding empty-item shipped orders, and deployed `OrderSummaryController.getSummary` + `orderSummary` LWC placed in the `Order_Record_Page` Right Sidebar (`0M0dL00000Jus1BSAR`). | **Corrections applied**: Added a **per-order tentative stock map** before committing into `runningStock` so a failing multi-item order rolls back tentative deductions cleanly while earlier valid orders succeed; fixed LWC rendering & verified live `orderSummary` (`ORD-1001`/`1002`/`1004`), Dynamic Forms `Cancel_Reason__c` visibility, and live UI trigger block (`Insufficient stock for Laptop Pro 14. Available: 40, Requested: 50`). |
| 4 | **Test** | **Executed & Verified** (`7/7` Passing; `97%` Coverage) | `Antigravity Multi-Agent Team` | Build A8 `OrderTriggerTest` (`>= 90%` coverage on `OrderTrigger` and `OrderTriggerHandler`, plus `OrderSummaryController` coverage) with `@TestSetup` and all required test methods (`shipOrder_reducesStock`, `shipOrder_insufficientStock_blocked`, `shipOrders_bulk200`, `nonShipStatus_noStockChange`, `discountValidation_blocksAbove30`, `shipOrders_partialSuccess_competingOrders`, `orderSummaryAndHandlerEdgeCases`). | Executed `OrderTriggerTest` in `QuickDeal Primary` after loading exact `A2` seed data (`484,500` gross / `403,550` non-cancelled net) and verifying all assertions and code coverage (`A8_Apex_Test_Coverage.png`). | **Results & review fixes**: **7/7 tests passed (`0` failures)** — `OrderTrigger` **100%**, `OrderTriggerHandler` **95%** (96% in Target), `OrderSummaryController` **100%**. Fixed `Minimum Access - QuickDeal Platform` profile FLS (`DEC-011`) caught during live `Meera` impersonation testing before finalizing. |
| 5 | **Deploy** | **Executed & Verified** (`0Afd200000X1ZK5CAN`) | `Antigravity Multi-Agent Team` | Retrieve `A1`–`A11` metadata (`80` files) from `QuickDeal Primary` (`00DdL00001BDyxB`) into `force-app/main/default/`, commit to Git (`c269d44`, `713a185`, `fbc4932`, `4510451`), and deploy with `RunSpecifiedTests` (`OrderTriggerTest`) to `QuickDeal Target` (`00Dd200000vSF05EAG`). | Scoped `manifest/package.xml` cleanly, retrieved `Order__c.workflow-meta.xml` (`Set_Status_Approved`, `Set_Status_Draft`), sanitized org-specific usernames to `rohitthakurlevel@wise-badger-wfyt8i.com`, and added stripped `Admin` profile permissions (`DEC-012`). | **Deployment findings & fixes**: Added missing `Workflow` (`Order__c`) after initial `0Afd200000X1S5iCAF` check (`71/72`), and added stripped `Admin` profile FLS (excluding `<userPermissions>`) after `0Afd200000X1YmDCAV` flagged `Account.Customer_Code__c` inaccessibility in `OrderTriggerTest.makeData`. Final deploy **`0Afd200000X1ZK5CAN`** succeeded: **`76/76` components (`0` errors)**, **`7/7` tests passed (`8,425ms`)**, `OrderTrigger` **100%**, `OrderTriggerHandler` **96%**, `OrderSummaryController` **100%**. |

---

## 6. A12 — Target Deployment Verification Output

```text
Target Org:        QuickDeal Target (00Dd200000vSF05EAG, rohitthakurlevel@wise-badger-wfyt8i.com)
Main Deploy ID:    0Afd200000X1ZK5CAN
Deploy Status:     Succeeded (43 source components / 76 metadata files deployed, 0 component errors)
Test Execution:    OrderTriggerTest — 7/7 passed, 0 failures (8,425 ms)
Code Coverage:     OrderTrigger 100% (2/2), OrderTriggerHandler 96% (67/70), OrderSummaryController 100% (44/44)
Follow-up Patch:   Granted OrderSummaryController Apex access on Order_Entry & Warehouse_Order_Read (0 errors in both orgs)
```
