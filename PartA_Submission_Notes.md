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

> **Environment & Tool Disclosure (`DEC-004`)**:
> - `QuickDeal Primary` (`00DdL00001BDyxB`) is a standard Trailhead Playground where **`Agentforce for Admins`** is not provisioned (`Learn More` shown in Setup; Flow Builder has no Einstein prompt icon).
> - **Tools actually used (transparent disclosure):** **`Antigravity`** (multi-agent coding, browser, and CLI orchestration) was used across Plan, Design, Build, Test, Deploy, and Monitor stages; **`DeepSeek`** computer-use harness was used for Part B screenshot capture guidance (`DEEPSEEK_SCREENSHOT_INSTRUCTIONS.md`). Because the assessment brief lists approved tools as examples (`Claude in VS Code`, `Cursor`, `Agentforce Vibes`, `GitHub Copilot`), **confirm approved-tool exception sign-off with your trainer / IT team per LevelShift policy prior to final submission.**

| # | ADLC Stage | Status | AI Tool | Prompt Used (Actual User Request Summary) | What the AI Produced | How Human / Peer Review Checked & Improved It |
|---|---|---|---|---|---|---|
| 1 | **Plan** | **Executed** | `Antigravity` | Asked the assistant to read the QuickDeal assessment PDF, log assumptions and ambiguities first (org count, user licenses, Agentforce availability, Data Loader/CLI), avoid creating unrequested local files, and propose a phased multi-agent plan with `agent.md`, `decision.md`, and `activity_log.md` before touching Salesforce. | Created `agent.md`, `decision.md` (`DEC-001`–`DEC-005`), and `activity_log.md`; identified the 2-org requirement (`A12`), `Salesforce` license cap (`1` remaining vs `3` needed), missing `Agentforce for Admins`, and seed-data-before-automation sequencing. | User confirmed Part A scope first, approved using **two Trailhead Playgrounds** under one login (`QuickDeal Primary` `00DdL00001BDyxB` + `QuickDeal Target` `00Dd200000vSF05`), and approved `Salesforce Platform` baseline profile + permission sets (`DEC-003`, `DEC-004`). |
| 2 | **Design** | **Executed** | `Antigravity` | Asked to audit Schema Builder objects after noticing two `Order` and two `Product` cards, confirm no duplicate custom objects existed, prepare the 4 `A2` CSV files (`Accounts`, `Products`, `Orders`, `OrderItems`), and design `A3`–`A5` cleanly following PDF specifications. | Confirmed only built-in standard `Order`/`Product2` appeared alongside custom `Order__c`, `Order_Item__c`, `Product__c`, and `Account`; generated all 4 CSVs in `csv/` and technical design specs in `DEC-007`–`DEC-009`. | Caught and corrected three design constraints: (1) set `Order_Item__c.Name` to Auto Number `OI-{0000}` so `OrderItems.csv` does not fail `REQUIRED_FIELD_MISSING`; (2) used Data Loader **Upsert** on `Id` for `Order_Item__c` external-ID lookups; (3) flattened `Sales_Manager_Access` PSG (`Order_Entry` + `Order_Approver`) because PSGs cannot nest another PSG. |
| 3 | **Build** | **Executed & Verified** (`QuickDeal Primary`) | `Antigravity` | Instructed parallel execution of `A3` formulas/validations, `A4` security (`Meera`/`Karthik`/`Ravi`), `A5` record types/layouts/compact layout, `A6` flows & approval process, `A7` bulkified trigger/handler, `A10` reports/dashboard/Sales Cloud, and `A11` Dynamic Forms + `orderSummary` LWC with zero hardcoded shortcuts. | Built and deployed `OrderTrigger`, `OrderTriggerHandler`, `InsufficientStockException`, `OrderSummaryController`, `orderSummary` LWC, 3 Flows, `High Value Order Approval`, layouts/record types, Sales Cloud conversion (`₹6,50,000`), and analytics reports/dashboard. | Added a **per-order tentative stock map** before committing to `runningStock` so a failing multi-item order rolls back cleanly without affecting valid peer orders; captured live UI screenshots (`A3_A5_UI_Verification.png`, `A6_Approval_Process.png`, `A6_Flow_Test.png`, `A11_ORD1001_LWC.png`). |
| 4 | **Test** | **Executed & Verified** (`9/9` Real `@isTest` Passing; `100%/96%/100%` Coverage) | `Antigravity` | Requested periodic testing checkpoints covering `A2` load verification, `A3`/`A5` UI rules, `A4` impersonation (`Meera`, `Karthik`, `Ravi`), `A7` live trigger checks, `A8` `OrderTriggerTest` (`>= 90%` coverage), `A9` SOQL/SOSL queries, and `A10` refreshed dashboard totals (`₹4,03,550`). | Ran `OrderTriggerTest` (**`9/9` real `@isTest` methods passed** — `OrderTrigger` **100%**, `OrderTriggerHandler` **96%**, `OrderSummaryController` **100%**), Data Loader loads (`0` errors), SOQL/SOSL runs, and live user impersonation tests (`DEC-010`, `DEC-011`). | Live `Meera` impersonation caught baseline FLS leak (`DEC-011`); Round-2/3 testing verified `High_Value_Requires_Approval`, `Cannot_Ship_Draft_Order`, airtight `Order_Reset_Approval_On_Draft` (resetting on `Draft`, `Discount_Percent__c`, or `Total_Amount__c` change), duplicate `Order_Product_Key__c`, Bulk Order Cancel guard, and Karthik submitting Meera's High Value order cleanly via Flow `faultConnector`. |
| 5 | **Deploy** | **Executed & Verified** (`0AfdL00000jqy30SAA` / `0Afd200000XbvCPCAZ`) | `Antigravity` | Directed retrieving all `A1`–`A11` metadata into SFDX source (`force-app/main/default/`), committing to Git with meaningful messages, deploying to `QuickDeal Target` (`00Dd200000vSF05EAG`) with `sf` CLI / `OrderTriggerTest`, and saving deployment verification evidence. | Scoped `manifest/package.xml` (`68.0`), baseline **`0Afd200000X1ZK5CAN`** (`76/76`, `7/7`), Round-1 **`0AfdL00000jqncESAQ`** / **`0Afd200000XbS8nCAF`** (`49/49`, `8/8`), Round-2 **`0AfdL00000jr2RaSAI`** / **`0Afd200000XbjkkCAB`** (`54/54`, `9/9`), and **Round-3 Primary `0AfdL00000jqy30SAA` / Target `0Afd200000XbvCPCAZ`** (**`55/55`, `0` errors, `9/9` tests, `100%/96%/100%`**). | Fixed deployment issues caught by dry runs: (1) added `Workflow` (`Order__c`) field updates (`Set_Approval_Completed`, `Reset_Approval_Completed`, `Set_Status_Approved`, `Set_Status_Draft`); (2) sanitized org-specific usernames via staged copy; (3) applied `System Administrator` FLS (`Read+Edit`) on `Approval_Completed__c` and `Order_Product_Key__c` post-deploy. |
| 6 | **Monitor** | **Executed & Verified** | `Antigravity` + `DeepSeek` *(earlier Part B guide)* | Asked to clean up disposable test records, verify live non-admin access across both orgs, review the full submission against every PDF requirement, and fix all confirmed review findings honestly before final submission. | Cleaned up disposable orders and Tasks; verified exact seed control totals (`ORD-1001`–`ORD-1006`, `Gross = ₹4,84,500`, `Non-cancelled Net = ₹4,03,550`, opening stock `40/200/120/60/80/90`); replaced synthetic HTML cards with real live Salesforce/Developer Console captures and rebuilt `QuickDeal_PartA_Screenshot_Pack_Final.pdf`. | Closed every Round-2 & Round-3 review gap: `Restrict_Terminal_Status_Changes` & `Cannot_Ship_Draft_Order` VRs (`7` active `Order__c` VRs), airtight `Order_Reset_Approval_On_Draft v2` flow, `{!ApprovalRequest.Internal_URL}` + `{!Order__c.Link}` in `High_Value_Order_Approval_Alert` email template (live check documented below), `Order_Submitted_Follow_up v2` fault path, `Cancel_Order v3` Bulk Order guard, `README.md` (`68.0`, working Part B URL, accurate sharing-rule note), and tracked `csv/results/`. |

---

## 6. A12 — Target Deployment Verification Output

> **Important A6 Demo Note (Throwaway Orders Required):** Run all **A6 live demo tests** (`Draft -> Submitted`, `Shipped`, and `Cancelled` transitions) on **throwaway test orders** and delete them afterward. Seed `ORD-1001` is already loaded as `Shipped` and locked by the `Restrict_Terminal_Status_Changes` validation rule, and shipping or cancelling any seed order (`ORD-1001`–`ORD-1006`) cannot be undone without altering control totals (`₹4,84,500` gross / `₹4,03,550` non-cancelled net) and opening stock (`40/200/120/60/80/90`).

```text
Primary Org:       QuickDeal Primary (00DdL00001BDyxBUAT)
  Latest Deploy:   0AfdL00000jqy30SAA — Succeeded (55/55 deployed, 0 component errors; earlier 0AfdL00000jr2RaSAI 54/54)
  Test Execution:  OrderTriggerTest (run 707dL00001emVWp) — 9/9 real @isTest passed, 0 failures (9,726 ms)
  Code Coverage:   OrderTrigger 100% (2/2), OrderTriggerHandler 95.7% (67/70; 95% DevConsole / 96% rounded), OrderSummaryController 100% (44/44) = 97% Overall
  Data Backfill:   11/11 seed Order_Item__c Order_Product_Key__c populated; Approval_Completed__c = true on ORD-1001 & ORD-1003

Target Org:        QuickDeal Target (00Dd200000vSF05EAG)
  Initial Deploy:  0Afd200000X1ZK5CAN — Succeeded (43 source components / 76 metadata files, 0 errors, 7/7 tests)
  Round-1 Deploy:  0Afd200000XbS8nCAF — Succeeded (49/49 deployed, 0 errors, 8/8 tests)
  Round-2 Deploy:  0Afd200000XbjkkCAB — Succeeded (54/54 deployed, 0 errors, 9/9 tests)
  Latest Deploy:   0Afd200000XbvCPCAZ — Succeeded (55/55 deployed, 0 component errors, username-sanitized stage)
  Test Execution:  OrderTriggerTest — 9/9 real @isTest passed, 0 failures (14,434 ms)
  Code Coverage:   OrderTrigger 100% (2/2), OrderTriggerHandler 95.7% (67/70), OrderSummaryController 100% (44/44) = 97% Overall

Active Config:     5 QuickDeal Flows Active (Cancel_Order v3, Create_Follow_up_Task v1, Order_Item_Set_Unique_Key v1,
                   Order_Reset_Approval_On_Draft v2, Order_Submitted_Follow_up v2), 7 Order__c Validation Rules Active
                   (incl. Cannot_Ship_Draft_Order), EmailTemplate High_Value_Order_Approval_Alert ({!ApprovalRequest.Internal_URL}, {!Order__c.Link}).
Email Check:       Setup Email Deliverability = All email (TLS Preferred); temp High Value submit as Meera created ProcessInstance
                   (Pending), ProcessInstanceWorkitem assigned to Karthik SalesManager, and review Task. EmailMessage = 0 and
                   OrgWideEmailAddress = [] (Trailhead Playgrounds do not log standard approval alerts in EmailMessage; verify
                   inbox delivery directly in Karthik's email or Setup Email Logs).
Post-Deploy Note:  System Administrator Read+Edit FLS granted on Order__c.Approval_Completed__c & Order_Item__c.Order_Product_Key__c in both orgs.
```
