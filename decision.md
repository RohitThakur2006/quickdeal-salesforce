# DECISION.md — QuickDeal Mini Project Decision Log

Every significant architectural, sequencing, tool, and implementation decision is recorded here along with the reasoning behind it.

---

## DEC-001: Initialize Core Tracking Files Only (`agent.md`, `decision.md`, `activity_log.md`)
- **Timestamp**: 2026-12-15 22:35 IST
- **Context**: User instructed to create `agent.md`, store all decisions with rationale in `decision.md`, maintain a separate start-to-end activity log, and NOT create any unnecessary/unrequested local files without asking permission first.
- **Decision**: Created only three local markdown files: `agent.md`, `decision.md`, and `activity_log.md`. Deferred creating any deliverable files (CSVs, SFDX project directories, screenshots, written docs, or Part B Python/SQL files) until the user answers clarifying questions and grants explicit permission.
- **Rationale**: Strictly honors the "no unrequested files on the laptop" rule while fulfilling the instruction to prepare context and logging files right away before starting execution.

## DEC-002: Pause Before Execution to Clarify Scope, Org Topology, and Blockers Upfront
- **Timestamp**: 2026-12-15 22:35 IST
- **Context**: Review of `QuickDeal_Mini_Project_Assessment.pdf` revealed several dependencies and potential constraints that cannot be assumed:
  1. The PDF includes both **Part A (Salesforce)** and **Part B (Python/SQLite)**, while the user prompt specifically referenced building on **Salesforce**.
  2. **A4** creates 3 new users (`Meera`, `Karthik`, `Ravi`) in addition to the Admin; standard Trailhead Playgrounds / Developer Editions only have 2 `Salesforce` licenses and 3 `Salesforce Platform` licenses.
  3. **A12** explicitly requires deploying to a **second org or sandbox** via Salesforce CLI, meaning one playground alone cannot satisfy A12.
  4. **A6** asks to use **Agentforce for Admins**, which may or may not be enabled depending on the playground/org type.
  5. **A2** specifies **Data Loader** (desktop/CLI tool) for Orders and Order Items alongside **Data Import Wizard** (browser).
  6. **Data sequencing risk**: Seed data (`ORD-1001`..`ORD-1006`) is required in unmodified state to verify A1, A2, A3, A9, A10, and A11 expected outputs, whereas A6/A7 tests mutate order statuses and product stock.
- **Decision**: Present all identified gaps, license/org questions, and a proposed phased agent-team plan to the user before touching Salesforce or creating deliverable files.
- **Rationale**: Directly aligns with the user's request ("ask me out now and then we can make proper plan toward going forward") and prevents rework, auto-number drift (`ORD-1001`..`ORD-1006`), or mid-build blockers.


## DEC-003: Part A (Salesforce) Only Scope & Two-Playground Strategy
- **Timestamp**: 2026-12-15 22:38 IST
- **Context**: User confirmed to focus solely on Part A (Salesforce) for now, deferring Part B (Database & Programming) until later, and delegated recommended technical decisions to us. User also preferred logging in once and creating an additional Trailhead Playground so everything for Part A can be built and deployed.
- **Decision**:
  1. Execute **Part A (`A1`–`A12`) only** in this phase.
  2. Use a **two-playground strategy** under one Trailhead login: one primary playground for building `A1`–`A11` and one secondary playground as the deployment target for `A12`.
  3. For `A4` user licenses (`Meera`, `Karthik`, `Ravi`), adapt cleanly to available org licenses (using `Salesforce Platform` minimum-access baseline profiles where `Salesforce` licenses are capped at 2 total in Developer/Playground orgs) and document the exact license assignment.
  4. Configure org locale/currency to INR (`en_IN` / Indian Rupee) if supported cleanly, or verify number formatting matches INR outputs (`403,550`, `484,500`).
- **Rationale**: Using two playgrounds under one Trailhead account satisfies `A12` second-org deployment without requiring separate credentials, while using `Salesforce Platform` licenses for `A4` avoids the 2-Salesforce-license cap in Trailhead Playgrounds.


## DEC-004: Primary Org Inspection Findings (`A4` Licenses, Currency, `A6` Agentforce)
- **Timestamp**: 2026-12-15 22:56 IST
- **Context**: Inspected `QuickDeal Primary` (`00DdL00001BDyxB`). Found Locale = `English (India)`, Currency = `English (India) - INR`, Time Zone = `Asia/Kolkata`, `Salesforce` licenses = 2 total (1 used by admin, 1 remaining), `Salesforce Platform` licenses = 3 total (3 remaining), and Agentforce/Einstein Generative AI Setup not provisioned in this standard Developer Edition playground.
- **Decision**:
  1. Keep org locale/currency as-is since it already defaults to `English (India) - INR`.
  2. For `A4` users (`Meera`, `Karthik`, `Ravi`), create a cloned minimum-access baseline profile using **`Salesforce Platform`** licenses (3 available) and grant all object, field, and app permissions via `Order_Entry`, `Order_Approver`, `Sales_Team`, and `Sales_Manager_Access`.
  3. Enable **Allow Reports** on `Product__c`, `Order__c`, and `Order_Item__c`, and **Allow Activities** on `Order__c` during `A1` so `A6` Follow-up Tasks and `A10` Reports work cleanly.
  4. Document the absence of `Agentforce for Admins` in standard Trailhead Playgrounds when we reach `A6`/`A12` (and inspect Flow Builder / Formula Editor during `A6` to verify whether any Einstein prompt helper exists there).
- **Rationale**: `Salesforce Platform` licenses cover Account, Task, Custom Objects, Flows, Approvals, Reports, and Dashboards uniformly for all 3 users without hitting the 1-remaining `Salesforce` license cap.

## DEC-005: Multi-Agent Team Architecture & Phase 1 Partitioning
- **Timestamp**: 2026-12-15 22:56 IST
- **Context**: User requested running a coordinated swarm of specialized agents, each holding a clear to-do list and delegating browser tasks, with periodic testing checkpoints.
- **Decision**: Define two specialist subagent roles (`salesforce-team-lead` with subagent+write tools and `data-tooling-lead` with write tools) and partition Phase 1 across three concurrent teams:
  - Team 1 (`Account_Product_Lead`): `Account.Customer_Code__c` + `Product__c` object & fields
  - Team 2 (`Order_Setup_Lead`): `Order__c` object & fields
  - Team 3 (`CSV_Tooling_Lead`): Create the 4 `A2` CSV files (`Accounts.csv`, `Products.csv`, `Orders.csv`, `OrderItems.csv`) and inspect Java/Data Loader/Git/SF CLI locally
  After Teams 1 & 2 finish, run sequential `Order_Item__c` junction + `Order__c` roll-up summaries (`A1` completion) to avoid parent-object locking or ordering conflicts.
- **Rationale**: Parallelizes independent object setup and local CSV/tool prep while preventing dependency failures (`Order_Item__c` requires both `Order__c` and `Product__c` to exist first).


## DEC-006: Direct Coordinator Dispatch of Parallel Browser Subagents
- **Timestamp**: 2026-12-15 23:02 IST
- **Context**: Both `salesforce-team-lead` nested subagents (`591d57bb` and `fd79372f`) failed to invoke `TypeName: "browser"` because `browser` is exclusively exposed to the top-level coordinator (which receives `BROWSER_HOST_FACTS` directly for verification).
- **Decision**: Retain specialist non-browser subagents (`data-tooling-lead`, code/test/doc subagents) for local/code/verification tasks, and dispatch all `browser` subagents directly from the top-level coordinator in parallel waves, assigning each browser subagent a distinct `Role` and explicit To-Do List with non-overlapping Salesforce objects/areas.
- **Rationale**: Preserves true parallel multi-agent execution and per-agent to-do lists while complying with the platform's host-verified browser execution boundary.


## DEC-007: `Order_Item__c` Auto Number & Deferring `Products` Custom Tab
- **Timestamp**: 2026-12-15 23:12 IST
- **Context**: Browser Agent A (`6286ba99`) created `Account.Customer_Code__c`, `Product__c`, and all 5 `Product__c` fields, while the optional `Products` Custom Tab wizard failed on Salesforce's cross-tab `MotifPicker` popup (`window.opener` is null). Also, `OrderItems.csv` in `A2` contains only `Order__r:Order_Ref__c`, `Product__r:Product_Code__c`, `Quantity__c`, and `Unit_Price__c` (no `Name` column).
- **Decision**:
  1. Make `Order_Item__c.Name` an **Auto Number** (`OI-{0000}`, starting at `1`) rather than Text so Data Loader inserts from `OrderItems.csv` succeed without needing an unrequested `Name` column.
  2. Defer creating the optional `Products` Custom Tab for now (either create via Metadata/SFDX in `A12` or ask user to select the Tab Style icon in UI if needed), since `Products` is already deployed and searchable/importable via Data Import Wizard.
- **Rationale**: Prevents `REQUIRED_FIELD_MISSING` errors on `OrderItems.csv` loading and avoids stalling on a non-blocking Salesforce Classic popup limitation.


## DEC-008: Revert from Teamwork Wrapper to Direct Multi-Agent Browser Swarm & SFDX Code Prep
- **Timestamp**: 2026-12-15 23:50 IST
- **Context**: User noted the `teamwork` workflow introduced unnecessary overhead/delays and explicitly requested returning to direct coordinator-managed parallel browser agents (multiple parallel agents for fast verification and building). Also, the uploaded Schema Builder screenshot (`media_1797358044077_bc364c76.jpg`) confirmed zero duplicate custom objects exist—only our custom `Order__c`, `Order_Item__c`, `Product__c`, standard `Account`, plus Salesforce's built-in standard `Order` and `Product2`.
- **Decision**:
  1. Terminated `teamwork` (`3e2c65a7`) and resumed direct parallel orchestration across 4 independent agents (`V1` A1/A2 Verification & Clean Schema Builder, `V2` A3 Formulas & Validation Rules, `V3` A4 Security & Access Setup, `T4` A7/A8/A11 Apex/LWC source creation in SFDX structure).
  2. Use `"Treat blank fields as zeroes"` for `Net_Amount__c` (`BLANKVALUE(Discount_Percent__c, 0)`), and `"Treat blank fields as blanks"` for `Days_Open__c`.
  3. Enable `Administrators Can Log in as Any User` in `Login Access Policies` (if not already active) so `Meera`, `Karthik`, and `Ravi` test cases in `A4` can be verified directly via Setup -> Users -> Login.
- **Rationale**: Maximizes true parallel throughput on disjoint Salesforce metadata areas while eliminating wrapper latency and keeping every piece independently verifiable.


## DEC-009: `A10` Analytics Report Architecture & Sales Cloud Standard `Product2` Usage
- **Timestamp**: 2026-12-16 11:57 IST
- **Context**: `A10` requires 3 core reports (`High Value Orders`, `Orders by Status`, `Industry by Status`), a 4-component dynamic dashboard (`QuickDeal Sales Overview`) that **excludes Cancelled orders** (Metric = `403,550`, Bar = per-account non-cancelled totals), and a Sales Cloud Lead-to-Opportunity conversion adding `10 x Laptop Pro 14` at `65,000` to the Standard Price Book (`Amount = 650,000`).
- **Decision**:
  1. Use the `Orders` (`Order__c`) standard report type (available because `Allow Reports` was enabled in `A1`) and store reports/dashboard in shared folders (`QuickDeal Reports`, `QuickDeal Dashboards`) since Dynamic Dashboards cannot reside in private folders.
  2. Keep `Orders by Status` unfiltered so it matches the `A10` report spec (`Cancelled 1 / 50,000`), and create companion source reports filtered `Status != Cancelled` (`Non-Cancelled Orders by Account` and `Non-Cancelled Orders by Status`) for the `QuickDeal Sales Overview` dashboard so the Metric (`403,550`), Bar, and Donut exclude Cancelled orders automatically.
  3. For the Sales Cloud Opportunity touchpoint, use Salesforce's standard `Product2` (`Laptop Pro 14`) and `Standard Price Book` (activating it if inactive and adding `Logistics` to Industry picklists if needed), because standard `OpportunityLineItem` only links to `Product2` / `PricebookEntry`.
- **Rationale**: Ensures every report row/chart matches both the `A10` report table and the `403,550` dashboard exclusion rule while cleanly bridging Salesforce Sales Cloud standard pricing objects.


## DEC-010: Session Isolation Around `A4` User Login Testing & Parallel Admin Batching
- **Timestamp**: 2026-12-16 12:52 IST
- **Context**: User requested launching `A10` completion, `A3`/`A5` verification, `A4` user login testing (`Meera`/`Karthik`/`Ravi`), and `A7`/`A8`/`A11` Apex deployment/testing in parallel. However, Salesforce's `"Administrators Can Log in as Any User"` replaces the shared browser profile's `sid` cookie across all open tabs on `.my.salesforce.com` / `.lightning.force.com`.
- **Decision**: Execute all System Administrator parallel agents concurrently first (`A10` `d44229f9`, `A3/A5 UI Verifier`, `A7/A8/A11 Apex Deployer & Tester`), and execute `A4` user impersonation tests (`Meera`, `Karthik`, `Ravi`) immediately after the Admin browser wave finishes (or right after `A2` loads `ORD-1005` so all 5 `A4` test cases including Ravi's manual share on `ORD-1005` verify in one clean pass).
- **Rationale**: Prevents mid-flight session hijacking (`Insufficient Privileges` errors across concurrent Admin browser tabs) while maximizing safe parallel throughput.


## DEC-011: Strip Profile Field-Level Security on `Minimum Access - QuickDeal Platform`
- **Timestamp**: 2026-12-16 15:33 IST
- **Context**: Independent user-impersonation verification (`82cecf7c`) caught a defect: **Meera SalesRep** could edit `Order__c.Discount_Percent__c` despite `Order_Entry` granting Read-Only FLS on that field. In Salesforce, once a Permission Set grants Object `Edit` on `Order__c`, Profile FLS `Edit` on a field is unioned with Permission Set FLS — and cloning `Standard Platform User` to `Minimum Access - QuickDeal Platform` preserved Profile FLS `Edit` on `Discount_Percent__c`.
- **Decision**: Strip field-level Read/Edit permissions on `Order__c` (especially unchecking `Edit` on `Discount_Percent__c`), `Order_Item__c`, and `Product__c` from `Minimum Access - QuickDeal Platform`, confirm `Order_Entry` has `Discount_Percent__c` Read-only, and re-verify `Meera` via login impersonation.
- **Rationale**: Ensures `Minimum Access - QuickDeal Platform` truly acts as a minimum-access baseline profile (`A4`) so Permission Sets (`Order_Entry` vs `Order_Approver`) exclusively control field editability.


## DEC-012: Target Deployment Sanitization & Scoped `Admin` Profile FLS (`A12`)
- **Timestamp**: 2026-12-16 20:25 IST
- **Context**: Retrieving full `A1`–`A11` metadata into `force-app/main/default/` and deploying to `QuickDeal Target` (`00Dd200000vSF05EAG`) surfaced three portability constraints:
  1. `Order__c.High_Value_Order_Approval` referenced `WorkflowFieldUpdate` actions (`Set_Status_Approved`, `Set_Status_Draft`), requiring `Workflow` (`Order__c`) to be included in `manifest/package.xml`.
  2. Approval Step 1 (`karthik.quickdeal@mindful-shark-wyquju.com`), Dashboard `<owner>`/`<runningUser>`, and Report/Dashboard folder `<sharedTo>` contained primary-org usernames that do not exist in `QuickDeal Target`.
  3. Deploying `Account.Customer_Code__c` without `Admin` profile FLS caused `OrderTriggerTest.makeData` to fail in `QuickDeal Target` (`fields being inaccessible on Sobject Account`).
- **Decision**:
  1. Keep `force-app/main/default/` in Git faithful to `QuickDeal Primary` (with `Order__c.workflow-meta.xml` committed).
  2. In our `A12` target deployment staging step, substitute primary-org usernames with `rohitthakurlevel@wise-badger-wfyt8i.com` and include a stripped `Admin.profile-meta.xml` (containing ONLY QuickDeal `classAccesses`, `fieldPermissions`, `objectPermissions`, `layoutAssignments`, `recordTypeVisibilities`, and `tabVisibilities` — stripping `<userPermissions>` to avoid org-feature mismatches).
- **Rationale**: Achieves clean zero-error `QuickDeal Target` deployment (`76/76` components) and full Apex test execution (`7/7` passing, `100%` trigger / `96%` handler / `100%` controller) while preserving clean primary-org source control.


## DEC-013: Round-3 Security, Integrity & Monetary-Bound Hardening (`2026-12-29`)
- **Timestamp**: 2026-12-29 IST
- **Context**: Final review surfaced edge-case integrity gaps across both parts: (a) Part A allowed mutating `Discount_Percent__c` or `Total_Amount__c` on an already `Approved` High Value order without resetting approval, lacked a `Draft -> Shipped` VR matching Part B, and missed `{!ApprovalRequest.Internal_URL}` in the approval email template; (b) Part B allowed `1e308` finite prices to produce `inf` totals and validated `saved.net()` only *after* `repo.add()` committed; (c) Part B Git history still contained an internal screenshot-instructions file.
- **Decision**:
  1. **Part A**: Upgraded `Order_Reset_Approval_On_Draft` to reset `Approval_Completed__c = false` & `Status__c = Draft` on `Draft`, `Discount_Percent__c`, or `Total_Amount__c` changes; added `Cannot_Ship_Draft_Order` VR (`7` active `Order__c` VRs); added `{!ApprovalRequest.Internal_URL}` to `High_Value_Order_Approval_Alert`; deployed to Primary (`0AfdL00000jqy30SAA`) and Target (`0Afd200000XbvCPCAZ`) (`55/55`, `9/9` tests, `100%/96%/100%`).
  2. **Part B**: Added `MAX_UNIT_PRICE = 1e12` / `MAX_MONETARY_VALUE = 1e15` in `models.py`, upper-bound CLI re-prompt in `main.py`, moved `order.gross()`/`order.net()` checks *before* `repo.add()` in `service.py` (`31/31` tests passing in `0.523s`), and scrubbed `DEEPSEEK_SCREENSHOT_INSTRUCTIONS.md` from Part B Git history via `git filter-branch` (`0dd2cf8`).
  3. **Docs**: Restored real Node.js `SyntaxError: Identifier 'o' has already been declared` in `debugging_log.md`, fixed `Warehouse_Team` public group note in root `README.md`, removed `secrets` from Part B `README.md`, documented `A6` throwaway-order requirement in `PartA_Submission_Notes.md`, and updated `test_report.md` to `31/31` with `CROSS JOIN` Q3 plan.
- **Rationale**: Eliminates every remaining approval-bypass, overflow, and documentation-accuracy gap across both repos without fabricating evidence.
