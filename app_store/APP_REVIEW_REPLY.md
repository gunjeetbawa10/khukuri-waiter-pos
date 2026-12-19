# App Store Connect — App Review Reply (Guideline 2.1 Information Needed)

Copy-paste the block below into **BOTH**:
1. **App Store Connect → Resolution Center / Reply to App Review** (directly under Apple's message)
2. **App Store Connect → 1.0 Prepare for Submission → App Review Information → Notes** (for future submissions)

---

```text
Thank you for reviewing Khukuri. Here is all of the requested information:

1. Physical Device Screen Recording:
Attached is a screen recording captured on a physical iPhone running the latest iOS. It starts from launching the Khukuri app on the Home Screen and demonstrates signing in with a Waiter PIN, viewing the live floor plan, opening a table, adding drinks from the menu, sending a round to the bar preparation queue, settling a bill with cash, and switching to the Admin account to view menu management and bar alcohol stock.
- Account registration / login / deletion: The app does not support public self-registration. Staff accounts are provisioned internally by the venue manager for Khukuri employees only, so public account creation and in-app account deletion do not apply.
- User-generated content: None. All records are internal restaurant operational data (tables, drink orders, stock counts).
- Paid content / features: None. The app is free with no paid digital features or In-App Purchases.

2. App Purpose & Target Audience:
Khukuri is a point-of-sale (POS) and floor service app built for restaurant and bar staff (waiters, bartenders, and venue managers) at Khukuri in the United Kingdom. It streamlines table service by synchronizing live table statuses, drink rounds sent to the bar, takeaway orders, daily takings, receipt printing, and bar alcohol stock levels across staff iPhones and iPads.
Note regarding Guideline 3.2: This app is intended for Khukuri venue staff, and we plan to distribute it via Unlisted App Distribution (direct link for staff devices) once approved.

3. Setup & Access Instructions (Demo Credentials):
No external hardware is required to test the app. Both Waiter and Admin demo accounts are ready to use:
- Waiter account: Tap "Manoj" on the sign-in screen and enter PIN: 2468
  • Floor tab: Tap any table to seat guests, add drinks from the Menu, and tap "Send to bar".
  • To prepare tab: View drink rounds sent to the bar and tap "Ready for pickup".
  • Payments: Open an occupied table, tap "Take payment", and select "Cash" (or Split) to settle a bill without needing a SumUp card reader.
  • Takeaway & Takings tabs: Create/view takeaway orders and review daily cash/card takings.
- Admin account: Tap the logout icon (top right) to return to sign-in, tap "Admin", and enter PIN: 1011
  • Stock tab: View bar alcohol stock levels, receive stock deliveries (manual selection works without scanning a barcode), and configure optional Bluetooth or Wi-Fi Epson receipt printers.
  • Menu tab: Edit drink names/prices or mark items unavailable ("86 it").

4. External Services & Platforms Used:
- Supabase (https://supabase.com): Backend database, realtime floor synchronization, and staff authentication.
- SumUp (https://sumup.com): Optional in-person physical card checkout via the official SumUp iOS app URL scheme (sumupmerchant://). Card payments are solely for physical food and beverages served at the restaurant; cash checkout works without SumUp installed.
- Optional Local Venue Hardware: Bluetooth thermal receipt printers (CoreBluetooth) and local Wi-Fi Epson ESC/POS receipt printers (local network TCP).
- No AI services, no advertising SDKs, and no third-party analytics or tracking SDKs are used.

5. Regional Differences:
The app functions identically across all regions with no regional feature or content differences. It is distributed only in the United Kingdom for Khukuri venue operations using GBP (£).

6. Regulated Industry / Protected Third-Party Material:
The app does not sell or deliver alcohol to consumers; it is strictly an internal hospitality POS and bar stock management tool used on-premises by licensed venue staff. All menu data, branding, and assets belong to Khukuri.

7. In-App Purchases:
Not implemented. The app is completely free and offers no digital goods, subscriptions, or In-App Purchases. All payments recorded in the app are for physical, in-person food and beverages served at the restaurant (Guideline 3.1.3(e)).
```
