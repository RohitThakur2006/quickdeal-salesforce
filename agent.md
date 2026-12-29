# AGENT.md — QuickDeal Mini Project Context & Operating Rules

## 1. Project Overview
- **Source Specification**: [QuickDeal_Mini_Project_Assessment.pdf](file:///c:/Users/rohit_t/OneDrive%20-%20LevelShift/Desktop/Mini%20Project/QuickDeal_Mini_Project_Assessment.pdf) (14 pages, 100 marks total).
- **Business Scenario**: **QuickDeal Electronics** — Sales Order & Inventory Management System (corporate orders, manager approvals for high-value orders, warehouse shipping & inventory updates). All amounts in **INR**.
- **Two Parts in PDF**:
  - **Part A (Salesforce — 50 marks)**: Configured & customized Salesforce org (objects, data load, formulas/validations, security, layouts/record types, flows & approval, Apex trigger & tests, SOQL/SOSL/GraphQL, reports/dashboard & Sales Cloud, Lightning App Builder & LWC, SFDX deployment & ADLC log).
  - **Part B (Database & Programming — 50 marks)**: Python CLI application (`QuickDeal Order Manager`) with SQLite, OOP, SQL queries, ACID transactions, unittest suite (`31/31` passing), security, docs, JSON export, and GitHub repo `quickdeal-orders`. *(Complete & verified.)*

## 2. Strict Working Rules (User Directives)
1. **Context Persistence**: Always keep `agent.md` updated with current state, org details, and constraints so context is never lost.
2. **File Creation Discipline (CRITICAL)**:
   - Do **NOT** create any extra or unnecessary local files on this laptop.
   - **Always ask the user's permission before creating any new local file** (except the explicitly authorized `agent.md`, `decision.md`, and `activity_log.md`).
   - Inside the Salesforce org, configuration/metadata changes may be made as required by the project.
3. **Decision Logging (`decision.md`)**: Every decision made (design, sequencing, technical choice, trade-off) must be recorded in `decision.md` along with the **why / rationale**.
4. **End-to-End Activity Log (`activity_log.md`)**: Maintain a separate chronological log covering all actions taken from start to finish: agent launches, browser agent delegations, task completions, testing checkpoints, results, and adjustments.
5. **Ask When Stuck or Unsure (Do Not Loop)**: If blocked (login, missing permissions, license limits, tool limitations, ambiguous requirements), **stop immediately and ask the user** rather than retrying repeatedly.
6. **Multi-Agent + Browser Execution**:
   - Work through coordinated specialist agents, each with a clear to-do list, delegating browser execution to `browser` subagents.
   - Ask the user for Salesforce login/org access whenever authentication or a second org/sandbox is needed.
7. **Periodic Testing & Review Checkpoints**: Perform structured verification/testing after major chunks of work (not excessively frequent, and not skipped until the very end), and record results in `activity_log.md`.
8. **Step-by-Step Confirmation**: Wait for the user's confirmation/answers before starting build execution.

## 3. Shared Business Rules (QuickDeal)
| # | Rule | Applies |
|---|------|---------|
| R1 | An order belongs to 1 customer and has >= 1 items. A product appears only once in an order. | A & B |
| R2 | Gross = sum(qty * unit_price). Net = Gross * (1 - Discount% / 100). Blank discount counts as 0. | A & B |
| R3 | Discount must be between 0 and 30 percent. | A & B |
| R4 | Net >= 100,000 is `High Value`; lower is `Standard`. | A & B |
| R5 | Status path: `Draft`, `Submitted`, `Approved`, `Shipped`, `Cancelled`. Cancellation always carries a reason. | A & B |
| R6 | Stock reduces only when Status becomes `Shipped`. All-or-nothing per order: if any item lacks stock, no stock changes for that order. | A & B |
| R7a | High Value orders require Sales Manager approval before `Approved`. | A only |
| R7b | Clerk can give discount up to 10%; > 10% requires Manager login. | B only |
| R8 | Cancelled orders are excluded from revenue figures. | A & B |

## 4. Shared Sample Data Summary (INR)
- **Customers (`C001`–`C004`)**:
  - `C001` (1): Apex Solutions | IT Services | Chennai | `accounts@apex.example`
  - `C002` (2): BrightEdge Retail | Retail | Bengaluru | `accounts@brightedge.example`
  - `C003` (3): Nova Healthcare | Healthcare | Coimbatore | `accounts@novahealth.example`
  - `C004` (4): Orion Education | Education | Hyderabad | `accounts@orion-edu.example`
- **Products (`P001`–`P006`, Opening Stock)**:
  - `P001` (1): Laptop Pro 14 | Computers | 65,000 | Stock 40
  - `P002` (2): Wireless Mouse | Accessories | 800 | Stock 200
  - `P003` (3): Mechanical Keyboard | Accessories | 3,500 | Stock 120
  - `P004` (4): Monitor 27 inch | Displays | 18,000 | Stock 60
  - `P005` (5): USB-C Dock | Accessories | 7,500 | Stock 80
  - `P006` (6): HD Webcam | Accessories | 2,500 | Stock 90
- **Seed Orders (`1001`–`1006`, 11 items, 66 units)**:
  - `1001`: Apex Solutions | 2026-11-03 | Shipped | 5% | P001x2, P002x5 | Gross 134,000 | Net 127,300 | High Value
  - `1002`: BrightEdge Retail | 2026-11-05 | Submitted | 0% | P003x10, P002x10 | Gross 43,000 | Net 43,000 | Standard
  - `1003`: Nova Healthcare | 2026-11-10 | Shipped | 10% | P004x5, P005x5 | Gross 127,500 | Net 114,750 | High Value
  - `1004`: Apex Solutions | 2026-11-12 | Cancelled | 0% | P006x20 | Gross 50,000 | Net 50,000 | Standard | Reason: `Customer postponed purchase`
  - `1005`: Orion Education | 2026-11-15 | Submitted | 5% | P001x1, P005x2 | Gross 80,000 | Net 76,000 | Standard
  - `1006`: BrightEdge Retail | 2026-11-18 | Shipped | 15% | P004x2, P003x4 | Gross 50,000 | Net 42,500 | Standard
- **Control Totals**: 6 orders | 11 order items | 66 units | Gross all orders = 484,500 | Net non-cancelled = 403,550 (5 orders) | High Value = 1001, 1003.
- **Note**: Seed orders are loaded directly with their statuses; opening stock is current stock and is NOT recalculated for seed orders already `Shipped`.

## 5. Part A (Salesforce) Task Checklist (A1–A12)
- **A1 (5m)**: Data Model (`Account.Customer_Code__c`, `Product__c`, `Order__c` Auto Number `ORD-{0000}` start 1001, `Order_Item__c` junction, Roll-up Summaries `Total_Amount__c` & `Item_Count__c`), Schema Builder screenshot, 4–5 line cascade/lookup note.
- **A2 (3m)**: Data Management (Data Import Wizard for Account + Product__c; Data Loader upsert on external IDs for Order__c + Order_Item__c; preserve success/error files).
- **A3 (5m)**: Formula Fields (`Net_Amount__c`, `Priority_Label__c`, `Days_Open__c`, `Account_Industry__c`) & 3 Validation Rules (Discount range R3, Cancellation reason R5, Item quantity > 0).
- **A4 (5m)**: Security & Access (Users Meera, Karthik, Ravi; minimum-access baseline profile; Permission Sets `Order_Entry`, `Order_Approver`; Permission Set Groups `Sales_Team` with muting & `Sales_Manager_Access`; FLS on `Discount_Percent__c`; OWD Private on `Order__c`, sharing rule to `Warehouse Team` for Approved orders, manual read-only share of ORD-1005 with Ravi).
- **A5 (2m)**: Page Layouts & Record Types (`Standard Order`, `Bulk Order`; `Order - Standard Layout`, `Order - Bulk Layout` with `Bulk Handling` section; Compact Layout with 5 fields).
- **A6 (6m)**: Flows, Approval Process & Migration (`Create Follow-up Task` auto-launched, `Order - Submitted Follow-up` record-triggered, `Cancel Order` screen flow + button, `High Value Order Approval`, Agentforce for Admins draft + log, 6–8 line Migration note).
- **A7 (6m)**: Apex Trigger (`OrderTrigger` after update, `OrderTriggerHandler.handleShipped`, `InsufficientStockException`, <= 2 SOQL & 1 DML per 200 orders, running stock map, partial-success safe, `addError` + `System.debug`).
- **A8 (5m)**: Apex Test Class (`OrderTriggerTest` with `@TestSetup`, >=90% coverage, 5 test methods).
- **A9 (2m)**: SOQL, SOSL & GraphQL (5 Developer Console tasks + screenshots + 3-line GraphQL comment).
- **A10 (4m)**: Reports, Dashboard & Sales Cloud (Tabular, Summary + donut, Matrix, Dynamic Dashboard `QuickDeal Sales Overview`, Sales Cloud Campaign `Nov Tech Refresh` -> Lead `Kavya Rao` / `Zenith Logistics` -> Standard Price Book -> Convert -> Opportunity `Zenith Logistics - Laptop Refresh` with 10x Laptop Pro 14 = 650,000).
- **A11 (3m)**: Lightning App Builder & LWC (`Order__c` Lightning Record Page with Dynamic Forms for `Cancel_Reason__c`, LWC `orderSummary` + `OrderSummaryController.getSummary`).
- **A12 (4m)**: Deployment & ADLC (SFDX project `force-app/main/default`, Git commits, deploy to second org/sandbox via SF CLI, 5–6 line Change Sets vs VS Code/CLI vs Copado comparison, AI-assisted dev log >= 4 entries).

## 6. Current State & Confirmed Scope
- **Status (2026-12-29)**: **Both Part A (Salesforce, A1–A12) and Part B (Python + SQLite, B1–B9) COMPLETE & VERIFIED** on the Desktop copy (`c:\Users\rohit_t\OneDrive - LevelShift\Desktop\Mini Project`).
- **Decisions Policy**: User approved using our recommended technical decisions, logged with rationale in `decision.md`.
- **Two Playgrounds Provisioned (2026-12-15)**:
  - **Primary Org (`QuickDeal Primary`)**: Org ID `00DdL00001BDyxB`, Launch `https://trailhead.salesforce.com/launch_org/24551552`, Lightning `https://mindful-shark-wyquju-dev-ed.trailblaze.lightning.force.com`, Setup `https://mindful-shark-wyquju-dev-ed.trailblaze.my.salesforce-setup.com`, Admin `rohitthakurlevel@mindful-shark-wyquju.com`, Locale `English (India)`, Currency `English (India) - INR`, Licenses: `Salesforce` (1 free), `Salesforce Platform` (3 free), Agentforce for Admins: not enabled in standard playground.
  - **Target Org (`QuickDeal Target`)**: Org ID `00Dd200000vSF05`, Launch `https://trailhead.salesforce.com/launch_org/24551566`, My Domain `https://wise-badger-wfyt8i-dev-ed.trailblaze.my.salesforce.com`, Lightning `https://wise-badger-wfyt8i-dev-ed.trailblaze.lightning.force.com`, Admin `rohitthakurlevel@wise-badger-wfyt8i.com`, Locale/Currency `English (India) - INR` (verified clean baseline).
- **Local Tools Installed & Ready**: VS Code (`code.cmd`), Python 3.12, Data Loader v67 (`C:\Users\rohit_t\dataloader\dataloader-67.0.0.jar`) + Zulu 21 JRE, **MinGit** (`git 2.56.1`), and **Salesforce CLI (`sf v2.163.3`)** at `%LOCALAPPDATA%\tools\sf-cli\bin\sf.cmd`.
- **Progress (`A1`–`A12` in `QuickDeal Primary`)**:
  - `A1`: Complete & verified (`Account.Customer_Code__c`, `Product__c`, `Order__c` `ORD-{0000}` start `1001`, `Order_Item__c` `OI-{0000}` Master-Detail, `Total_Amount__c` & `Item_Count__c`, clean screenshot `screenshots/A1_Schema_Builder.png`).
  - `A2`: **Complete & verified** — `Accounts.csv` (`4`), `Products.csv` (`6`) via Data Import Wizard (`0` errors); `Orders.csv` (`6`) & `OrderItems.csv` (`11`) via Data Loader v67 (`0` errors, logs in `csv/results/`). Control totals verified: `Gross = 484,500`, `Non-cancelled Net = 403,550`.
  - `A3`: **Complete & verified** (4 formulas on `Order__c` + 3 Active validation rules, including `Item_Quantity_Positive` verified in UI).
  - `A4`: **Complete & verified** (Roles, `Minimum Access - QuickDeal Platform` stripped FLS/CRUD, `Meera`/`Karthik`/`Ravi`, Permission Sets with `OrderSummaryController` access, PSGs w/ muting, OWD `Private`, `Warehouse Team`, Sharing Rule, manual share on `ORD-1005`; all 3 users verified live via impersonation: `Meera` read-only Discount & muted Delete, `Karthik` Discount `12%` & `ORD-1009` access, `Ravi` strictly `ORD-1005` + `Approved` orders Read-Only).
  - `A5`: **Complete & verified** (`Order - Standard Layout`, `Order - Bulk Layout`, `Standard Order` / `Bulk Order`, `Order Compact Layout`).
  - `A6`: **Complete & verified** (`Create Follow-up Task` subflow, `Order - Submitted Follow-up` active w/ fault path, `Cancel Order` screen flow + Bulk/terminal guards, `Order_Reset_Approval_On_Draft` upgraded to reset on `Draft`/`Discount_Percent__c`/`Total_Amount__c`, `High Value Order Approval` + `High_Value_Order_Approval_Alert` w/ `{!ApprovalRequest.Internal_URL}`). *Note: run A6 live demos on throwaway orders — seed `ORD-1001` is `Shipped` and locked by `Restrict_Terminal_Status_Changes`.*
  - `A7`/`A8`: **Complete & verified** in both orgs (`OrderTrigger` `100%`, `OrderTriggerHandler` `96%`, `OrderSummaryController` `100%`; `OrderTriggerTest` **`9/9` real `@isTest` passing**; `7` active `Order__c` VRs incl. `Cannot_Ship_Draft_Order`).
  - `A9`: **Complete & verified** (`c8417db2`, all 5 SOQL/SOSL queries verified in Developer Console, `screenshots/A9_Developer_Console_SOSL.png`).
  - `A10`: **Complete & verified** (`Nov Tech Refresh` -> `Kavya Rao` -> `Zenith Logistics - Laptop Refresh` Opportunity ₹650,000, 5 Reports, Dynamic Dashboard `QuickDeal Sales Overview` refreshed & verified in `screenshots/A10_Dashboard_Verified.png`).
  - `A11`: **Complete & verified** (`OrderSummaryController` deployed & 100% covered; `orderSummary` LWC deployed via SDR `0AfdL00000jPoMHSA0`; `Order Record Page` `0M0dL00000Jus1BSAR` Org Default with Dynamic Forms + `Order Items` + `orderSummary` LWC verified live on `ORD-1001`/`1002`/`1004` in `screenshots/A11_ORD1001_LWC.png`).
  - `A12`: **Complete & verified** (`sfdx-project.json` & `manifest/package.xml` API `68.0`, Round-3 deploys Primary **`0AfdL00000jqy30SAA`** & Target **`0Afd200000XbvCPCAZ`** both **`55/55`, `0` errors, `9/9` tests, `100%/96%/100%`**; earlier `0AfdL00000jr2RaSAI` / `0Afd200000XbjkkCAB` `54/54`, `0AfdL00000jqncESAQ` / `0Afd200000XbS8nCAF` `49/49`, baseline `0Afd200000X1ZK5CAN` `76/76`).
  - **Part B (`quickdeal-orders/`)**: **Complete & verified** — `31/31` `unittest` passing (`0.523s`), `MAX_UNIT_PRICE=1e12` / `MAX_MONETARY_VALUE=1e15`, pre-commit `gross()`/`net()` check in `service.py`, `queries.sql` Q2 non-cancelled join + Q7 `Coimbatore` + Q8 `CROSS JOIN` index plan, clean `report.json` & `app.log` (`S8=N -> 3260500.00`), `git filter-branch` history scrub (`DEEPSEEK_SCREENSHOT_INSTRUCTIONS.md` removed from history; `0dd2cf8`).
- **Permissions**: User confirmed both Part A (Salesforce, A1–A12) and Part B (Python & SQLite, B1–B9), approved recommended decisions, and granted permission for CSVs, screenshots, documentation, and final deliverables.
