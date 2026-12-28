# Page 5/47 · 03 Subscription and renewal states

The approved panels are cropped from original handoff PDF pages 5–6. Each reference and running Flutter Web capture is 393 × 844. The Web app used the real More → Subscription and locked Dashboard → Renew subscription opening paths with synthetic `Demo Networks` fixture data. The renewal POSTs in this preview went only to the local fixture repository; no production payment request was made.

| Approved PDF | Running Flutter Web |
| --- | --- |
| **03 Your SaaS subscription** ![PDF subscription](reference/03_subscription_light_phone.png) | ![Flutter subscription](current/03_subscription_light_phone.jpg) |
| **03B Subscription review** ![PDF review](reference/03B_subscription_review_light_phone.png) | ![Flutter review](current/03B_subscription_review_light_phone.jpg) |
| **03A Renew subscription** ![PDF renewal](reference/03A_renew_light_phone.png) | ![Flutter renewal](current/03A_renew_light_phone.jpg) |
| **03E Renewal pending** ![PDF pending](reference/03E_renewal_pending_light_phone.png) | ![Flutter pending](current/03E_renewal_pending_light_phone.jpg) |
| **03F Renewal failed** ![PDF failed](reference/03F_renewal_failed_light_phone.png) | ![Flutter failed](current/03F_renewal_failed_light_phone.jpg) |
| **03G Renewal confirmed** ![PDF confirmed](reference/03G_renewal_confirmed_light_phone.png) | ![Flutter confirmed](current/03G_renewal_confirmed_light_phone.jpg) |

The page 03 card order, action order, theme colors, amount formatting, and dynamic renewal date now follow the handoff. The local review state returns with Back without a new route or API read. The pending state retains the attempt, reads status by ID, and does not send another request on reopen. Failed and confirmed captures were driven by distinct fixture statuses. The confirmed state displays a next renewal date only when the backend supplies `valid_until`.

The approved PDF contains a simulated OS status bar and bottom navigation on every panel. Flutter Web does not render the OS chrome, and the existing app opens the subscription as a pushed page and renewal as a modal sheet, so bottom navigation is not visible there. The renewal sheet also retains the Dashboard behind its top edge. These remain material visual differences, so **no 99/100 visual score is assigned**. 03B shows an honest “limits unavailable” message because the subscription API has no plan-limit fields; the PDF’s specific location/router/staff limits cannot be claimed from production data. The pending PDF’s masked phone suffix and 03G’s saved voucher draft also lack corresponding verified API fields in this workflow.

Additional running captures: [03 English dark](current/03_subscription_dark_phone.jpg), [03B English dark](current/03B_subscription_review_dark_phone.jpg), [03 Kiswahili dark](current/03_subscription_sw_dark_phone.jpg), [03B Kiswahili dark](current/03B_subscription_review_sw_dark_phone.jpg). Widget tests exercised page 03 and 03B in English and Kiswahili, light and dark; they also covered pending resume, cross-device pending ID, failed retry with a new key, and confirmed payment with ACTIVE entitlement. A separate test confirmed that Done reloads the Dashboard and management unlocks only when the refreshed Dashboard reports ACTIVE. Kiswahili light and the renewal states in dark mode do not have separate screenshot evidence. Production billing and callback settlement remain unverified.
