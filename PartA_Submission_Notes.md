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
| 3 | **Build** | **Planned — Pending Org Execution & Verification** | `Claude Code` / `Antigravity Multi-Agent Team` | Build A7 `OrderTrigger` (`after update`), `OrderTriggerHandler.handleShipped`, `InsufficientStockException`, and A11 `OrderSummaryController` + `orderSummary` LWC. Must enforce `<= 2` SOQL and `1` DML per 200 orders, no SOQL/DML in loops, exact error string `Insufficient stock for {Product Name}. Available: {n}, Requested: {n}`, and partial-success safety (`Database.update(..., false)`). | Prompted for a bulkified `OrderTriggerHandler` maintaining a `Map<Id, Decimal>` running stock map, guarding empty-item shipped orders, and supporting `OrderSummaryController.getSummary` (`with sharing`, `@AuraEnabled(cacheable=true)`). | **Design review corrections**: Added a **per-order tentative stock map** before committing into `runningStock` so a failing multi-item order (e.g., `ORD-1008`: `P003 x 3` valid, `P001 x 50` insufficient) rolls back its tentative deductions cleanly while allowing earlier valid orders (`ORD-A`) in the same `Database.update(orders, false)` save to succeed; normalized integer formatting to omit trailing `.0` in exception text; set A6 Approval Process approver explicitly to `Karthik` so Admin/test contexts with null `ManagerId` do not fail. |
| 4 | **Test** | **Planned — Pending Org Execution & Verification** | `Claude Code` / `Antigravity Multi-Agent Team` | Build A8 `OrderTriggerTest` (`>= 90%` coverage on `OrderTrigger` and `OrderTriggerHandler`, plus `OrderSummaryController` coverage) with `@TestSetup` and 5 required test methods (`shipOrder_reducesStock`, `shipOrder_insufficientStock_blocked`, `shipOrders_bulk200`, `nonShipStatus_noStockChange`, `discountValidation_blocksAbove30`). | Prompted for isolated Apex tests using `Test.startTest()`/`Test.stopTest()` for the 200-order bulk test, strict `Assert.*` messages, and verification of A3 validation rules and A7 partial-success DML. | **Review guardrails**: Confirmed `@TestSetup` creates independent test stock (`40`, `120`, `200`, `1000` for bulk) and checks exact error strings (`Discount must be between 0 and 30 percent.`); deferred execution until `sf` CLI is installed/authenticated and A1–A2 seed data is verified unmodified (`484,500` gross / `403,550` non-cancelled net) before running mutation tests. |
| 5 | **Deploy** | **Planned — Pending Org Execution & Verification** | `Claude Code` / `Antigravity Multi-Agent Team` | Retrieve A1–A11 metadata from `QuickDeal Primary` (`00DdL00001BDyxB`) into SFDX (`force-app/main/default`), commit to Git, and deploy via `sf project deploy start` to `QuickDeal Target` (`00Dd200000vSF05`). Cannot deploy org-specific standard profiles or hardcoded primary-org usernames. | Prompted for a scoped `manifest/package.xml`, `.gitignore`, `sfdx-project.json`, and deployment sanitization checklist prior to target deployment. | **Review corrections**: Scoped `manifest/package.xml` to project metadata only (custom objects, fields, Apex, triggers, flows, LWC, layouts, record types, permission sets, PSGs, sharing rules, reports/dashboard, flexipage, approval process), explicitly excluding unportable standard profiles and flagging org-specific user references (`Karthik` in Approval Process, Dashboard `runningUser`, report folder shares) for target-org sanitization before `sf project deploy start`. |
