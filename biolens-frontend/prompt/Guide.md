# BioLens: Master Mobile UI/UX Architecture & Complete Navigation Blueprint

**Prepared for Team Opus (Group 32)**  
**Status:** 100% Finalized Master Reference Guide (Mobile App Architecture)  
**Core Journey:** `Receive → Understand → Track → Share`

---

## 1. Master Feature-to-Navigation Map (All 12 Project Features)

This table shows exactly where each of your **12 proposed project features** lives in the mobile app and how the user navigates to it:

| # | Proposed Project Feature | Primary Location in App | Exact User Navigation Path |
| :--- | :--- | :--- | :--- |
| **01** | **Lab report storing & management** (Search, filter, view, delete) | **Tab 2: Reports (`📄`)** | Tap **Tab 2 (`Reports`)** $\rightarrow$ Use top search bar or filter chips (*Date, Lab, Abnormal*) $\rightarrow$ Tap any report card to view or swipe/tap trash icon to delete (with confirmation dialog). |
| **02** | **AI analysis of user medical data** (Plain-language summary, urgency, next steps) | **Tab 2: Reports (`📄`)** *(Inside Report Detail)* | Tap **Tab 2 (`Reports`)** $\rightarrow$ Tap a report card $\rightarrow$ View the **"AI Plain-Language Summary"** card at the top, followed by **"Biomarker Range Bars"** and **"Suggested Next Steps"**. |
| **03** | **Family profiles / family collaboration** (Bidirectional invites, View-Only vs. Privileged, Dependents) | **Tab 5: Family (`👨‍👩‍👧`)** + **Top Header Banner** | Tap **Tab 5 (`Family`)** $\rightarrow$ Create a dependent (`+ Add Dependent`), invite a caregiver (`+ Invite`), or request access (`+ Request Access`) $\rightarrow$ Tap **`[Switch to Profile]`** to view/manage their account. |
| **04** | **Lab results delivered digitally through a healthcare workflow** | **Tab 2: Reports (`📄`)** + **Top Notification Bell (`🔔`)** | Lab Admin submits report via Lab Portal $\rightarrow$ Patient receives push/in-app alert in **Top Bell (`🔔`)** $\rightarrow$ Report appears automatically in **Tab 2 (`Reports`)** with badge `🏥 Delivered by Lab`. |
| **05** | **Conversational AI health assistant** | **Tab 3: AI Chat (`✨`)** + **Shortcut in Tab 2** | **Path A:** Tap **Tab 3 (`AI Chat`)** directly for general or multi-report health questions.<br>**Path B:** Inside any report in **Tab 2**, tap the floating **`[ 💬 Ask AI about this report ]`** button at the bottom-right. |
| **06** | **Long-term health trends / graphs** | **Both Tab 1 (`🏠 Home`) & Tab 2 (`📄 Reports`)** | **Path A (In Report):** Tap **Tab 2** $\rightarrow$ Open a report $\rightarrow$ Tap any **Biomarker Range Bar** to smoothly expand its multi-report **Historical Trend Graph** right below it.<br>**Path B (On Home):** Tap **Tab 1 (`Home`)** $\rightarrow$ Scroll to the **"Goals & Trends"** card and pick a pinned biomarker. |
| **07** | **Health Timeline** (Chronological report & event history) | **Tab 2: Reports (`📄`)** | Tap **Tab 2 (`Reports`)** $\rightarrow$ Reports and lab deliveries are organized in a vertical **Chronological Timeline** sorted by date. |
| **08** | **Doctor / provider access to patient records** (QR & Expiring Link) | **Tab 4: Doctor Share (`🩺`)** | Tap **Tab 4 (`Doctor Share`)** $\rightarrow$ Tap **`[ + Grant Temporary Doctor Access ]`** $\rightarrow$ Select reports & expiry duration $\rightarrow$ Generate **QR Code & Expiring Link** + view **Access Audit Logs**. |
| **09** | **Print / share AI analysis report** | **Tab 2: Reports (`📄`)** *(Inside Report Detail)* | Tap **Tab 2 (`Reports`)** $\rightarrow$ Open a report $\rightarrow$ Tap **`[ 🖨️ Print / Export AI Summary ]`** in the top-right header to generate a PDF labeled *"AI-generated supplementary information"*. |
| **10** | **In-app customer support / service rating** | **Top-Right Header Bar (`🎧`)** | Tap the **Customer Support / Help Icon (`🎧`)** in the persistent top-right header $\rightarrow$ Tap **`[ + New Support Ticket ]`** $\rightarrow$ Once resolved by System Admin, tap **`[ ⭐ Rate Support (1–5 Stars) ]`**. |
| **11** | **Health dashboard with summary, active insights & goals** | **Tab 1: Home (`🏠`)** | Default landing screen upon login (**Tab 1: `Home`**) $\rightarrow$ Displays Quick Summary Stats, Longitudinal AI Lifestyle/Meal Insights, and the Interactive Goal Progress Bar (`+ Set Health Goal`). |
| **12** | **Automatic anonymization of uploaded health data** | **Tab 2: Reports (`📄`)** *(Upload Modal)* + **Profile (`⚙️`)** | Tap **`[ + Upload Report ]`** in Tab 1 or Tab 2 $\rightarrow$ During the **5-Stage Processing Tracker**, Stage 3 explicitly executes and displays **`🛡️ Protecting personal information (PII Anonymized)`**. |

---

## 2. Global Mobile App Shell (Persistent Elements)

Every main screen in the BioLens mobile app shares a consistent, calm, medical-grade shell:

### A. Persistent Top Header Bar
1. **Left Side — Active Profile Context:**
   * **Normal Mode (Own Account):** Shows user avatar + `"Good morning, Randinu 👋"`.
   * **Switched Mode (Managing Family Member):** Transforms into a high-visibility sticky banner across the very top of the screen:
     * *View-Only Example:* `👁️ Viewing: Kamala Perera (View-Only)  [ ↩️ Switch Back ]`
     * *Privileged Example:* `⚙️ Managing: Kamala Perera (Privileged)  [ ↩️ Switch Back ]`
     * *Dependent Example:* `🛡️ Managing Dependent: Seeya (Grandfather)  [ ↩️ Switch Back ]`
2. **Right Side — Utility Icons:**
   * **Notification Bell (`🔔`):** Opens slide-down/modal list of alerts (*New lab report received, AI analysis ready, Family request received, Doctor accessed your shared link*).
   * **Customer Support & Service Rating (`🎧`):** Opens the Support Helpdesk modal where users raise tickets, chat with System Admins, and submit 1–5 star ratings.
   * **Profile & Settings (`⚙️`):** Opens personal account details (Name, Email, DOB, Password) and the plain-language **Privacy & Anonymization Center**.

### B. Persistent 5-Tab Bottom Navigation Bar
```text
┌──────────────┬──────────────┬──────────────┬──────────────┬──────────────┐
│   🏠 Home    │  📄 Reports  │  ✨ AI Chat  │ 🩺 Dr. Share │  👨‍👩‍👧 Family   │
└──────────────┴──────────────┴──────────────┴──────────────┴──────────────┘
```

---

## 3. Tab-by-Tab & Screen-by-Screen Detailed Breakdown

---

### TAB 1: Home Dashboard (`🏠 Home`)
**Purpose:** Answers *"What is happening with my health right now?"* in one calm, scannable view without inventing a fake numerical "health score."

#### What It Contains:
1. **Quick Health Summary Row (3 Compact Cards):**
   * **Total Reports:** e.g., `12 Stored` (Last: 14 Oct 2026)
   * **Tracked Biomarkers:** e.g., `18 Within Range` (Green text + icon)
   * **Needs Attention:** e.g., `2 Above Range` (Amber/Red text + icon — *Glucose, LDL*)
2. **Longitudinal AI Health & Lifestyle Insights Card (Powered by Last 3–5 Reports):**
   * Uses accumulated, anonymized biomarker data across recent reports to detect multi-report patterns:
     * **Pattern Alert:** *"📈 **Upward Trend Detected:** Your Fasting Blood Glucose ($102 \rightarrow 108 \rightarrow 115\text{ mg/dL}$) has gradually increased over your last 3 reports."*
     * **Personalized Meal & Activity Suggestions:** *"🥗 **Suggested Habits:** Consider swapping refined white rice for red/low-GI rice, reducing coconut milk in daily curries, and taking a 30-minute brisk walk after dinner."*
     * **Clinical Next Step & Disclaimer:** *"🩺 Discuss an HbA1c test at your next checkup. ℹ️ AI-generated lifestyle guidance; not a medical diagnosis."*
3. **Interactive "Health Goals & Pinned Trend" Card:**
   * **Pinned Biomarker Selector:** Dropdown pill to switch between favorite biomarkers (e.g., *Fasting Glucose*, *Total Cholesterol*, *Hemoglobin*).
   * **Mini Multi-Report Trend Line Graph:** Plots the last 3–5 report values against the green shaded Reference Range band.
   * **Health Goal Progress Bar:**
     * Shows: **Starting Value** ($126\text{ mg/dL}$) $\rightarrow$ **Current Value** ($110\text{ mg/dL}$) $\rightarrow$ **Target Goal** ($\le 99\text{ mg/dL}$ by Dec 2026).
     * Visual progress bar calculated via:
       $$\text{Progress \%} = \frac{\vert{}\text{Starting Value} - \text{Current Value}\vert{}}{\vert{}\text{Starting Value} - \text{Target Value}\vert{}} \times 100$$
     * Automatically updates via OCR whenever a new report arrives.
   * **`[ + Set Health Goal ]` Button:** Opens a bottom sheet where the user picks a biomarker and chooses either:
     * *Option A (Default):* **Auto-Suggested Normal Reference Range** (e.g., $\le 99\text{ mg/dL}$ from lab OCR).
     * *Option B:* **Custom Doctor-Advised Target** + Target Date.
4. **Latest Report Quick Card & `[ + Upload New Report ]` CTA:**
   * Shows the most recent report with 1-tap buttons to **`[ View Analysis ]`** or **`[ + Upload Lab Report ]`**.

---

### TAB 2: Reports Timeline, Upload & Report Detail (`📄 Reports`)
**Purpose:** The central repository for receiving, uploading, searching, viewing, and analyzing laboratory reports.

#### Screen 2A: Chronological Reports Timeline (Main View of Tab 2)
* **Top Action Bar:**
  * Prominent **`[ + Upload Lab Report ]`** button (disabled/locked if viewing a family member in *View-Only* mode).
  * **Search Bar:** Search by test name, biomarker, or lab name (e.g., *"Lipid"*, *"Asiri"*, *"Glucose"*).
  * **Filter Chips:** `All` | `Needs Attention (Abnormal)` | `Delivered by Lab 🏥` | `Manual Upload 📄` | `Date Range`.
* **Vertical Chronological Timeline Feed:**
  * Grouped by month/year. Each report card displays:
    * **Report Title & Lab Name:** e.g., *Full Blood Count & Fasting Glucose — Asiri Health*
    * **Source Badge:** `🏥 Lab Integration` or `📤 Manual Upload`
    * **Date & Processing Status Badge:** `Ready`, `Analyzed`, `Processing`, or `Failed`
    * **Key Highlight Pill:** e.g., `⚠️ 2 Values Above Reference Range` or `✅ All 12 Biomarkers Normal`
    * **Quick Actions:** Tap card to open **Report Detail**, or tap `🗑️` to delete (prompts *"Confirm deletion?"* dialog and logs to `AuditLog`).

#### Screen 2B: Add Report & 5-Stage Honest Processing Modal
* Triggered when tapping **`[ + Upload Lab Report ]`**.
* **Input Options:** `[ 📷 Take Photo of Paper Report ]` or `[ 📁 Choose PDF / Image from Device ]` + Lab Name & Test Date inputs.
* **5-Stage Processing Stepper (No Fake Percentage Bars):**
  1. `✅ 1. Report received`
  2. `✅ 2. Extracting medical information (OCR)`
  3. `🔄 3. Protecting personal information (Stripping PII: Name, NIC, Phone)`
  4. `⏳ 4. Storing health data`
  5. `⏳ 5. Preparing AI analysis`
* Includes a calm **"🛡️ Your Privacy is Protected"** card explaining automatic PII anonymization (`sanitizePII`).

#### Screen 2C: Single Report Detail, Biomarker Range Bars & Expandable Trends
When a user taps any report card in Tab 2, it opens the rich **Report Detail View**:
* **Top Header:** Back button, Report Title, Lab Name, Date, and **`[ 🖨️ Print / Share AI Summary ]`** button (generates printable supplementary PDF).
* **View Mode Toggle:** **`[ ✨ AI Analysis & Biomarkers ]`** vs. **`[ 📄 Original Lab Document (PDF/Image Viewer) ]`** (supports zoom, pan, download).
* **Section 1 — Mandatory Medical Disclaimer Banner:**
  * *"ℹ️ AI-generated information is for educational purposes only and does not replace professional medical advice or diagnosis."*
* **Section 2 — AI Plain-Language Summary ("In Simple Terms"):**
  * Bullet-pointed, easy-to-read explanation of what the report means overall, plus an **Urgency Indicator Badge** (`Within Expected Range`, `Worth Monitoring`, `Discuss with a Doctor`, `Seek Timely Attention`) and non-diagnostic **Possible Associations** badged with **`[ This is not a diagnosis ]`**.
* **Section 3 — Interactive Visual Biomarker Range Bars (`BiomarkerResult`):**
  * Every extracted biomarker is displayed as a visual card:
    * **Header:** Biomarker Name (e.g., *Fasting Blood Glucose*) + Measured Value (`115 mg/dL`) + Text Status Badge (`⚠️ Above Reference Range`).
    * **Visual Range Bar:** A horizontal track showing `Low` | `Normal Reference Range (70 – 99 mg/dL)` | `High`, with a pin/marker showing exactly where the user's `115 mg/dL` sits.
    * **Tap-to-Expand Historical Trend Graph (`TrendGraph`):**
      * Tapping any biomarker card smoothly expands a drawer right underneath it showing how that specific biomarker changed across all previous reports ($\ge 2$ data points renders the line chart with reference bands; $< 2$ data points shows *"Not enough historical data yet — upload at least 2 reports to see trends"*).
* **Section 4 — Suggested Next Steps:**
  * Actionable lifestyle, meal, and follow-up cards.
* **Bottom-Right Floating Action Button (FAB):**
  * **`[ 💬 Ask AI about this report ]`** $\rightarrow$ Tapping this jumps directly to **Tab 3 (`✨ AI Chat`)** with this specific report pre-loaded as context!

---

### TAB 3: Conversational AI Health Assistant (`✨ AI Chat`)
**Purpose:** A Gemini-style conversational interface where users can ask questions about a specific report, compare past results, or ask general health questions.

#### How It Works & Navigation Flows:
1. **Context Banner at Top of Chat:**
   * If opened via the **`[ 💬 Ask AI about this report ]`** button from Tab 2, a pill at the top shows: `📎 Context: Lipid Profile (14 Oct 2026)  [ ✕ Switch to All Records ]`.
   * If opened directly via **Tab 3 (`✨ AI Chat`)**, it shows: `🧬 Using your BioLens Health Records` (or `🌐 General Health Information`).
2. **Starter Prompt Chips (On Empty Chat):**
   * *"Explain my latest abnormal results in simple terms"*
   * *"What changed between my last two reports?"*
   * *"What Sri Lankan meals can help lower my cholesterol?"*
   * *"What questions should I ask my doctor at my next visit?"*
3. **Chat Message Bubbles:**
   * **User Messages:** Right-aligned bubbles.
   * **BioLens AI Responses:** Left-aligned cards with structured bullet points, links to relevant reports/trends, and an automatic footer disclaimer (`includesDisclaimer = true`).
4. **View-Only Caregiver Lock:**
   * If a caregiver is currently switched into a family member's account in **View-Only Mode**, the chat input bar is locked with a calm notice: *"🔒 AI Chat is restricted in View-Only mode. Request Privileged Access or switch back to your personal account."*

---

### TAB 4: Temporary Doctor Access & Record Sharing (`🩺 Doctor Share`)
**Purpose:** Lets patients securely share selected lab reports and AI summaries with a doctor during a consultation via an expiring QR code or link—requiring **no account login** for the doctor.

#### What It Contains:
1. **Primary CTA — `[ + Grant Temporary Doctor Access ]` (Opens Wizard Modal):**
   * **Step 1 (Select Records):** Checkboxes to pick specific lab reports from the timeline + a separate toggle: `[✓] Include BioLens AI Supplementary Summary`.
   * **Step 2 (Set Expiry Duration):** Quick pills for `⏱️ 1 Hour` | `📅 24 Hours` | `🗓️ 7 Days` | `Custom`.
   * **Step 3 (Confirm & Generate):** Generates a high-contrast **Scannable QR Code** right on the phone screen (so the doctor can scan it across the desk) + a **`[ 🔗 Copy Shareable Link ]`** button (to send via WhatsApp/Email).
2. **Active Shares Section (`TemporaryAccessGrant`):**
   * Cards showing currently active links/QR codes, which reports are shared, a live countdown timer (e.g., *Expires in 42 mins*), a `[ Show QR ]` button, and a red **`[ Revoke Access Now ]`** button (with confirmation dialog).
3. **Immutable Access Audit Logs (`AuditLog`):**
   * A transparent history log at the bottom showing every time a doctor opened a link/QR code (e.g., *"🩺 Dr. Perera (via QR Token #84A) viewed Lipid Profile — 18 Oct 2026, 4:15 PM"*).
4. **Doctor's External Read-Only Web View (What the Doctor Sees):**
   * When the doctor scans the QR or opens the link, they see a clean, read-only clinical view with tabs for **Original Lab PDF**, **Extracted Biomarkers & Trends**, and **Shared AI Supplementary Summary** (if included)—or *"Link no longer valid"* if expired/revoked.
5. **View-Only Caregiver Lock:**
   * If a caregiver is in **View-Only Mode**, creating or revoking doctor shares on behalf of the relative is disabled (`🔒 Requires Privileged Access`).

---

### TAB 5: Family Health Profile Collaboration (`👨‍👩‍👧 Family`)
**Purpose:** Handles elderly care, child dependents, and bidirectional family permissions while enforcing strict account security.

#### Mode A: What You See When in Your OWN Personal Account
When you are in your own profile and tap **Tab 5 (`👨‍👩‍👧 Family`)**, the screen is organized into **3 clear sections**:

1. **Section 1: "Profiles I Manage (Caregiver Access)"**
   * Lists family members whose profiles you are authorized to access:
     * *Card 1 (Linked Adult):* **Kamala Perera (Mother)** — Badge: `⚙️ Privileged Access` — Button: **`[ Switch to Profile → ]`**
     * *Card 2 (Linked Adult):* **Sunil Perera (Father)** — Badge: `👁️ View-Only Access` — Button: **`[ Switch to Profile → ]`**
     * *Card 3 (Caregiver-Created Dependent):* **Seeya (Grandfather - No Email)** — Badge: `🛡️ Dependent Sub-Profile` — Button: **`[ Switch to Profile → ]`**
   * **Two Action Buttons at the Bottom of Section 1:**
     * **`[ + Request Access to Family Member ]`**: Opens a modal where you type an existing relative's email/phone and choose `View-Only` or `Privileged Access` to send them an access request.
     * **`[ + Add Dependent Profile ]`**: Opens a modal (Full Name, Relationship, Date of Birth, Guardian Consent checkbox) to create a managed dependent sub-profile (`isDependentAccount = true`) for a child or elderly relative without a smartphone/email.

2. **Section 2: "Pending Requests (Incoming & Outgoing)"**
   * **Incoming Requests (Action Required):**
     * e.g., *"📩 **Nimal Perera (Son)** is requesting **Privileged Access** to your health profile."* $\rightarrow$ Buttons: **`[ ✅ Approve ]`** (with dropdown to downgrade to *View-Only* if preferred) or **`[ ❌ Deny ]`**.
   * **Outgoing Requests:**
     * e.g., *"⏳ Request sent to **Sunil Perera** for Privileged Access (Pending approval)"* $\rightarrow$ Button: `[ Cancel Request ]`.

3. **Section 3: "Who Can Access My Account"**
   * Lists family members who currently have access to *your* personal health records.
   * Includes a 1-tap toggle to change their scope (`View-Only` $\leftrightarrow$ `Privileged Access`) and a red **`[ Revoke Access ]`** button.
   *Includes **`[ + Invite Family Member ]`** if you want to proactively invite someone to view/manage your account.

---

#### Mode B: What You See in Tab 5 (`👨‍👩‍👧 Family`) While SWITCHED INTO a Family Member's Profile
To prevent confusing "nested account switching" (switching from your account $\rightarrow$ Mother's account $\rightarrow$ Father's account) and protect account ownership, **Tab 5 transforms into an "Active Caregiver Session & Permissions" screen** when viewing someone else's profile:

| Active Switched State | What Appears Inside Tab 5 (`👨‍👩‍👧 Family`) | What Appears in Top-Right Profile Settings (`⚙️`) |
| :--- | :--- | :--- |
| **1. Linked Adult Account (`View-Only Mode`)** | • **Session Card:** *"Viewing: Kamala Perera (Mother)"* + **`[ ↩️ Switch Back to My Account ]`**<br>• **Permission Checklist:** ✅ View Dashboard, Reports & Trends; 🔒 Upload, Goals, AI Chat & Doctor Share Locked.<br>• **Upgrade Button:** **`[ ⬆️ Request Privileged Access from Kamala ]`** | ❌ **Blocked / Read-Only:** Caregiver cannot edit Kamala's Name, Email, Phone, or Password. |
| **2. Linked Adult Account (`Privileged Access Mode`)** | • **Session Card:** *"Managing: Kamala Perera (Mother)"* + **`[ ↩️ Switch Back to My Account ]`**<br>• **Permission Checklist:** ✅ Full access to Dashboard, Reports Upload, Goals, AI Chat & Doctor QR Sharing.<br>• **Ownership Notice:** *"Family access permissions and personal credentials can only be changed by the account owner (Kamala)."* | ❌ **Blocked / Read-Only:** Even with Privileged Access, a caregiver **cannot** change an adult account owner's Name, Email, or Password. |
| **3. Caregiver-Created Dependent (`isDependentAccount = true`)** | • **Session Card:** *"Managing Dependent: Seeya (Grandfather)"* + **`[ ↩️ Switch Back to My Account ]`**<br>• **Editable Dependent Profile Form:** Because the caregiver created and owns this sub-profile, they **CAN** edit **Dependent Name**, **Date of Birth**, **Gender**, and **Relationship** right here, or delete/transfer the profile. | ✅ **Editable by Caregiver:** Redirects to the Editable Dependent Profile Form. |

---

## 4. Non-Patient Portals (For Complete System Coverage)

While the 5-tab mobile layout above is the **Patient & Caregiver App**, your system also includes three lightweight operational views (primarily used on Web/Tablet, or accessible via role-based login):

1. **Doctor / Provider Temporary View (No Login Required via QR/Link):**
   * Opens immediately when a doctor scans a patient's QR code from Tab 4. Displays shared reports, extracted biomarkers, trend graphs, and shared AI summaries in read-only mode until `expiryTimestamp`.
2. **Laboratory Admin Portal (`UserRole.LAB_ADMIN`):**
   * Operational screen where lab staff log in, enter a Patient Email/ID, attach a digital lab report PDF (`sendLabReportViaIntegration`), and monitor Sent / Processing / Failed delivery queues.
3. **System Admin Portal (`UserRole.SYSTEM_ADMIN`):**
   * Admin dashboard showing platform metrics (Total Users, Reports Processed, Connected Labs) and the **Customer Support Ticket Queue** where admins reply to and resolve tickets submitted via the patient app's top-right `🎧` icon (strictly isolated from private patient medical data).

---

## 5. Summary of Total Screens Ready for Prototyping

Everything is now 100% locked in, consistent, and traceable to your SRS and UML diagrams:
* **Top Global Bar:** Profile Switcher / Caregiver Banner + Notification Bell `🔔` + Support & Rating `🎧` + Profile Settings `⚙️`.
* **Tab 1 (`🏠 Home`):** Summary Stats + Longitudinal AI Lifestyle/Meal Insights + Pinned Biomarker Trend & Goal Progress Bar (`+ Set Goal`).
* **Tab 2 (`📄 Reports`):** Chronological Timeline + 5-Stage OCR/Anonymization Upload Modal + Report Detail (AI Summary, Biomarker Range Bars, Tap-to-Expand Trend Graphs, Printable PDF, and Floating Ask-AI Button).
* **Tab 3 (`✨ AI Chat`):** Context-Aware Health Chatbot with starter prompts & disclaimers (locked in View-Only mode).
* **Tab 4 (`🩺 Doctor Share`):** Expiring QR & Link Generator Wizard + Active Shares + Access Audit Logs (locked in View-Only mode).
* **Tab 5 (`👨‍👩‍👧 Family`):** Manage Profiles, Bidirectional Requests (`Invite` & `Request Access`), `+ Add Dependent Profile`, and Context-Aware Caregiver Session screen when switched in.