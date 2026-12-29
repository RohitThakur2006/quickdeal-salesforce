# QuickDeal Electronics — Sales Order & Inventory Management System

This repository contains **QuickDeal**, a two-part mini project implementing identical business rules (**R1–R8**) and shared sample data (`C001`–`C004`, `P001`–`P006`, Orders `1001`–`1006`, non-cancelled net total **`₹4,03,550.00`**) across:

- **Part A — Salesforce (`quickdeal-salesforce`):** Root SFDX project (`force-app/main/default/`, `manifest/package.xml`, `csv/`, `screenshots/`, `QuickDeal_PartA_Screenshot_Pack_Final.pdf`).
- **Part B — Database & Programming (`quickdeal-orders/`):** Standalone Python + SQLite CLI application, SQL queries, automated `unittest` suite, docs, and Git repository. See [github.com/RohitThakur2006/quickdeal-orders](https://github.com/RohitThakur2006/quickdeal-orders).

---

## Salesforce Orgs (Part A)

> No passwords, OAuth tokens, or session credentials are stored in this repository. Authenticate locally via `sf org login web`.

| Role | Friendly Name | Org ID | API Version | Locale / Currency |
| --- | --- | --- | --- | --- |
| **Source / Primary Org** | `QuickDeal Primary` | `00DdL00001BDyxBUAT` (`00DdL00001BDyxB`) | `68.0` | `English (India) - INR` (`Asia/Kolkata`) |
| **Target Deploy Org (A12)** | `QuickDeal Target` | `00Dd200000vSF05EAG` (`00Dd200000vSF05`) | `68.0` | `English (India) - INR` |

---

## SFDX Project Structure (`force-app/main/default/`)

| Folder | Contents |
| --- | --- |
| `objects/` | `Account.Customer_Code__c`, `Product__c`, `Order__c` (auto-number `ORD-{0000}`, formulas, roll-ups, validation rules, record types, compact layout), `Order_Item__c` (junction, `OI-{0000}`, formula, validation) |
| `layouts/`, `flexipages/`, `tabs/`, `quickActions/` | `Order - Standard Layout`, `Order - Bulk Layout`, `Order_Record_Page` (Dynamic Forms + `orderSummary` sidebar), `Cancel_Order_Action` |
| `flows/`, `approvalProcesses/`, `workflows/` | `Create_Follow_up_Task`, `Order_Submitted_Follow_up`, `Cancel_Order` (with Bulk/terminal guards & fault screen), `Order_Item_Set_Unique_Key` (before-save duplicate guard), `Order_Reset_Approval_On_Draft` (resets approval on `Draft`/discount/total changes), `High_Value_Order_Approval` (unlocked final approval + `Set_Approval_Completed`), `Order__c` field updates |
| `permissionsets/`, `permissionsetgroups/`, `mutingpermissionsets/`, `roles/`, `groups/`, `sharingRules/` | `Order_Entry`, `Order_Approver`, `Warehouse_Order_Read`, `Sales_Team`, `Sales_Manager_Access`, `Sales_Team_Muted`, `Sales_Manager_Muted`, Role Hierarchy, `Warehouse_Team`, `Approved_Orders_to_Warehouse` |
| `classes/`, `triggers/`, `lwc/` | `InsufficientStockException`, `OrderTriggerHandler`, `OrderTrigger`, `OrderTriggerTest`, `OrderSummaryController`, `orderSummary` LWC |
| `reports/`, `dashboards/` | `QuickDealReports` (5 reports) & `QuickDeal_Dashboards/XhQoqzrpGVDtfRSVOMThyVxUpkEWtx` (`QuickDeal Sales Overview`) |

Additional root artefacts:
- `sfdx-project.json` — SFDX configuration (`sourceApiVersion`: `68.0`)
- `manifest/package.xml` — Full scoped metadata manifest for A1–A11 (`68.0`)
- `csv/` — Shared sample data CSVs and Data Loader results (`csv/results/` for `Orders` and `OrderItems`; `Accounts` and `Products` were loaded via Data Import Wizard, which records job counts in Setup → Bulk Data Load Jobs without generating local CSV result files)
- `screenshots/` — Individual PNG captures for A1–A12
- [QuickDeal_PartA_Screenshot_Pack_Final.pdf](./QuickDeal_PartA_Screenshot_Pack_Final.pdf) — Captioned screenshot pack (all A1–A12 real live evidence screenshots)
- [PartA_Submission_Notes.md](./PartA_Submission_Notes.md) — A1 cascade/lookup note, A6 migration note, A9 GraphQL comment, A12 tool comparison, honest ADLC log (`Antigravity` + `DeepSeek` disclosed), and deploy output
- [decision.md](./decision.md) & [activity_log.md](./activity_log.md) — Architectural decision log (`DEC-001`–`DEC-013`) and chronological execution log

---

## CSV Load Order (A2 — Shared Sample Data)

Load the four CSVs **before activating** automation/validation rules that modify stock or block test transitions:

1. **`csv/Accounts.csv`** (4 rows: `C001`–`C004`) — **Data Import Wizard** (`0` errors)
2. **`csv/Products.csv`** (6 rows: `P001`–`P006`, opening stock) — **Data Import Wizard** (`0` errors)
3. **`csv/Orders.csv`** (6 rows: `ORD-1001`–`ORD-1006`) — **Data Loader v67** Upsert on `Order_Ref__c` (`csv/results/Orders_success.csv`, `0` errors)
4. **`csv/OrderItems.csv`** (11 rows) — **Data Loader v67** Upsert using external IDs `Order__r:Order_Ref__c` and `Product__r:Product_Code__c` (`csv/results/OrderItems_success.csv`, `0` errors)

Control totals after loading: **`6` orders | `11` order items | `₹4,84,500.00` gross | `₹4,03,550.00` non-cancelled net**.

---

## Deploy & Run Apex Tests (A8 & A12)

### Authenticate Orgs

```powershell
sf org login web --alias quickdeal-primary
sf org login web --alias quickdeal-target
```

### Deploy Metadata to Target Org

> **Important org-specific notes:** The `Approved_Orders_to_Warehouse` sharing rule references the **`Warehouse_Team` public group** (not a user). Org-specific **usernames** that reference the Primary org appear in **`High_Value_Order_Approval`** (approval step), **`QuickDeal Sales Overview` dashboard** (owner & running user), and the **report & dashboard folders** (`QuickDealReports`, `QuickDeal_Dashboards`). Before deploying to a different target org, copy `force-app/` to a staging folder, replace those usernames with the Target org's equivalent user(s), and run the deploy from the staged copy. After deploying, grant `System Administrator` `Read+Edit` FLS on `Order__c.Approval_Completed__c` and `Order_Item__c.Order_Product_Key__c` (since deploying without full Profile XML does not auto-grant Admin FLS on newly added custom fields).

```powershell
# 1. Stage & replace org-specific usernames if deploying to a different org
# 2. Deploy metadata
sf project deploy start `
  --manifest manifest/package.xml `
  --target-org quickdeal-target `
  --test-level RunSpecifiedTests `
  --tests OrderTriggerTest
# 3. Post-deploy: grant System Administrator Read+Edit FLS on Approval_Completed__c & Order_Product_Key__c
```

### Verified Deployment Outputs (`A8` & `A12`)

- **Primary Org Deploy ID (Latest):** `0AfdL00000jqy30SAA` (`Succeeded` — `55/55` deployed, `0` errors; earlier `0AfdL00000jr2RaSAI` `54/54`)
  - **`OrderTriggerTest`:** **`9/9` real `@isTest` methods passed**, `0` failures
- **Target Org Deploy ID (Latest):** `0Afd200000XbvCPCAZ` (`Succeeded` — `55/55` deployed, `0` errors; earlier `0Afd200000XbjkkCAB` `54/54`, `0Afd200000XbS8nCAF` `49/49`, baseline `0Afd200000X1ZK5CAN` `76/76`)
  - **`OrderTriggerTest`:** **`9/9` real `@isTest` methods passed**, `0` failures
- **Code Coverage (Both Orgs):**
  - `OrderTrigger`: **`100%`**
  - `OrderTriggerHandler`: **`96%`**
  - `OrderSummaryController`: **`100%`**
- **Active Automation & Guards (Both Orgs):** `5` Flows (`Order_Item_Set_Unique_Key`, `Order_Reset_Approval_On_Draft` resetting on `Draft` / `Discount_Percent__c` / `Total_Amount__c` changes, `Order_Submitted_Follow_up` with fault path, `Cancel_Order` with Bulk/terminal guards, `Create_Follow_up_Task`), `7` `Order__c` Validation Rules (incl. `Cannot_Ship_Draft_Order`, `Restrict_Terminal_Status_Changes`, `High_Value_Requires_Approval`), and `High_Value_Order_Approval_Alert` Email Template (with `{!ApprovalRequest.Internal_URL}`).
- **Post-Deploy Step:** Granted `System Administrator` `Read+Edit` FLS on `Order__c.Approval_Completed__c` and `Order_Item__c.Order_Product_Key__c` in both orgs; `Order_Item_Set_Unique_Key` Flow confirmed `Active`; backfilled `11` seed `Order_Item__c` keys & `Approval_Completed__c = true` on `ORD-1001`/`ORD-1003` in Primary.
- **Historical Patch:** Granted `OrderSummaryController` Apex class access on `Order_Entry` and `Warehouse_Order_Read` across both orgs (`0` errors).
- **Org-Specific Note:** Approval-step, dashboard (owner/running user), and folder-share usernames are replaced via a staged copy before deploying to `QuickDeal Target` (`Approved_Orders_to_Warehouse` uses the `Warehouse_Team` public group; no passwords or tokens stored in Git).

### Run Apex Tests Manually

```powershell
sf apex run test `
  --tests OrderTriggerTest `
  --result-format human `
  --code-coverage `
  --target-org quickdeal-primary
```

---

## Part B — Python & SQLite (`quickdeal-orders/`)

Refer to [https://github.com/RohitThakur2006/quickdeal-orders](https://github.com/RohitThakur2006/quickdeal-orders) for setup, password hashing details, SQL queries (`Q1`–`Q8`), `unittest` commands (`31/31` passing), `report.json`, and Git branch workflow (`feature/discount-policy` → `main`).
