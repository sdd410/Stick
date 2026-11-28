# Play Console checklist for 1.2.0

Do these in order. Code is done; this part is only in the Play Console.

1. Once the payments profile is verified:
   - create subscription `stick_pro` with base plans `monthly` (Rs 49 / $1.99) and `yearly` (Rs 299 / $9.99), and offer `yearly-free-trial` (7 days, new customers) on `yearly`;
   - create one-time product `stick_pro_lifetime` (Rs 699 / $19.99).
2. Settings -> License testing: add the testers' Gmail addresses. Do this **before** testing billing.
3. App content:
   - Sign-in details -> "Yes", with reviewer instructions (a license tester account);
   - recheck Data safety (purchase history is handled by Google, not collected by Stick).
4. Store listing: add the Pro line to the full description.
5. Release 1.2.0 through "Release to Play":
   - internal track with `pro_unlocked=false`, for real purchase tests;
   - closed testing with `pro_unlocked=true`.
6. Internal-track billing test plan (license testers). This proves billing works without the INTERNET permission:
   - purchase each plan (monthly, yearly with trial, lifetime);
   - restore after a reinstall;
   - pending UPI payment;
   - cancel, and refund.
   If billing fails without INTERNET, **stop and decide** before going further (do not add the permission silently: the privacy policy, Data safety and PR checks all say there is none).

Production comes later, from `master` with `pro_unlocked=false`. After the production launch, finish BillDesk payout verification.
