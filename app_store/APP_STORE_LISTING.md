# App Store Connect Submission Kit — Khukuri

Everything you need to copy-paste into **App Store Connect** to publish **Khukuri** (`com.khukuribar.waiterpos`) on TestFlight, the App Store, or Unlisted App Distribution.

---

## 1. App Information

- **App Name** *(30 chars max)*: `Khukuri` *(7 chars)*
- **Subtitle** *(30 chars max)*: `Restaurant & Bar Waiter POS` *(27 chars)*
- **Bundle ID**: `com.khukuribar.waiterpos`
- **SKU**: `khukuri-waiter-pos-01`
- **Primary Language**: English (U.K.)
- **Primary Category**: Business
- **Secondary Category**: Food & Drink
- **Content Rights**: Does not contain third-party content (or confirm you own/license your menu & brand assets)
- **Age Rating**:
  - **Alcohol, Tobacco, or Drug Use or References**: `Infrequent/Mild` *(the app includes bar drink menus and alcohol bottle stock tracking for restaurant staff)*
  - All other categories: `None`
  - Resulting rating: **12+** (expected)

---

## 2. Version Information (1.0.0)

### Promotional Text *(170 chars max — editable without a new build)*
```text
Fast table service, bar prep queues, SumUp card checkout, receipt printing, and barcode alcohol stock control — built for Khukuri restaurant and bar staff.
```
*(156 chars)*

### Description
```text
Khukuri is a dedicated point-of-sale and floor service app for restaurant and bar staff on iPhone and iPad.

KEY FEATURES
• Live Floor Plan — View every table at a glance (empty, occupied, bill requested, or needs cleaning) and seat guests in seconds.
• Fast Table Ordering — Browse categorized drinks and menu items, add rounds to open tickets, and send orders straight to the bar.
• Bar Preparation Queue — Track incoming drink rounds and mark items picked up as they are served.
• Flexible Payments — Settle bills with cash, split payments, or tap-to-pay via the SumUp app, with automatic receipt numbering.
• Receipt Printing — Print customer bills and paid receipts to your venue's Bluetooth thermal printer or Wi-Fi Epson printer.
• Takeaway & Daily Takings — Manage takeaway orders and review cash, card, and tip totals at the end of service.
• Bar Stock & Barcode Scanning — Receive alcohol stock deliveries using the device camera, track remaining pours in millilitres, and spot low-stock bottles early.
• Staff PIN Sign-In — Quick 4-digit PIN switching for waiters and venue managers, with automatic idle sign-out.

NOTE
Khukuri is designed for authorized venue staff with an active staff PIN.
```

### Keywords *(100 chars max, comma-separated, no spaces after commas)*
```text
pos,waiter,restaurant,bar,table,orders,drinks,stock,inventory,receipt,printer,sumup,hospitality
```
*(95 chars)*

### URLs
Hosted via **GitHub Pages** from `docs/` on `gunjeetbawa10/khukuri-waiter-pos`:
- **Privacy Policy URL**: `https://gunjeetbawa10.github.io/khukuri-waiter-pos/privacy-policy.html`
- **Support URL**: `https://gunjeetbawa10.github.io/khukuri-waiter-pos/support.html`
- **Marketing URL** *(optional)*: `https://gunjeetbawa10.github.io/khukuri-waiter-pos/`

### Copyright
```text
© 2026 Khukuri
```

### What's New in This Version (1.0.0)
```text
Initial release of Khukuri Waiter POS with live floor plan, table ordering, bar prep queue, SumUp card checkout, Bluetooth and Wi-Fi receipt printing, and bar stock management.
```

---

## 3. App Privacy Questionnaire (App Store Connect)

In **App Store Connect → App Privacy**:

- **Do you or your third-party partners collect data from this app?**
  - **Yes** *(Staff login email/PIN credentials and venue operational records synced to Supabase)*
- **Data Types to declare**:
  - **Contact Info → Email Address** (or **Identifiers → User ID**):
    - Purpose: **App Functionality** (staff authentication)
    - Linked to the user's identity: **Yes**
    - Used for tracking: **No**
- **Tracking**: **No** (no IDFA, no ads, no third-party analytics SDKs).
- **Camera / Bluetooth / Local Network**: Used strictly on-device for barcode scanning and local venue receipt printing; not uploaded or shared.

---

## 4. Export Compliance

Already set in `ios/Runner/Info.plist`:
- `ITSAppUsesNonExemptEncryption = false`
- Uses only standard HTTPS/TLS encryption provided by iOS.

---

## 5. App Review Information

- **Sign-In Required**: **Yes**
- **Demo Account**:
  - **Username / Staff Member**: Select `Manoj` (Waiter) or `Admin` (Manager) on the sign-in screen
  - **Password / PIN**: Enter your active test staff PIN *(provide a dedicated reviewer PIN from your Supabase staff table before submitting)*
- **Notes for App Review**:
  ```text
  Khukuri is an internal point-of-sale and floor management app for restaurant and bar staff.

  HOW TO TEST:
  1. On the sign-in screen, tap the staff member name listed in the Sign-In Information and enter the 4-digit PIN.
  2. Floor Plan: Tap any table to seat guests, add drinks from the menu, and send rounds to the bar.
  3. Prepare Queue: Switch to the Prepare tab to view and mark drinks ready.
  4. Payments: Open a table and tap Pay to test cash payment or split billing.
  5. Admin / Stock (when signed in as Admin): View alcohol bottle stock levels and menu items.

  OPTIONAL HARDWARE NOTE:
  - Card payments hand off to the external SumUp app via URL scheme (`sumupmerchant://`), which is optional; cash payments work without SumUp installed.
  - Bluetooth receipt printing and Epson Wi-Fi receipt printing are optional venue hardware features; all ordering, table management, and payment flows work without a printer connected.
  - Camera permission is used only when tapping "Scan barcode" on the Admin Stock screen to scan bottle barcodes.
  ```

---

## 6. Unlisted App Distribution (Optional — Recommended for Private Staff Use)

If you only want your own restaurant staff to install Khukuri (not searchable on the public App Store):
1. Submit the app normally for App Review (using the demo PIN and notes above).
2. Request **Unlisted App Distribution** via Apple's form: https://developer.apple.com/contact/request/unlisted-app/
3. Once approved, Apple gives you a direct App Store link that only your staff can use to install the app on their iPhones and iPads (no 90-day TestFlight expiry).

---

## 7. Screenshots Included

Ready-to-upload screenshots (opaque RGB PNGs, no alpha channel) are in:
- **iPhone 6.9" Display (`1320 × 2868`)**: `app_store/screenshots/iphone-6.9/`
- **iPad 13" Display (`2064 × 2752`)**: `app_store/screenshots/ipad-13/`

App Store Connect automatically scales 6.9" iPhone and 13" iPad screenshots down for smaller iPhone and iPad screen sizes.
