# Page 2/47 · Password recovery request

The approved PDF panels and running Flutter Web captures below are each 393 × 844. The Web run used the same page widgets with synthetic fixture data, light theme, and English. It made no production API call.

| Approved PDF | Running Flutter Web |
| --- | --- |
| **01B Request password reset** ![PDF request](reference/01B_request_password_reset_phone.png) | ![Flutter request](current/01B_request_password_reset_light_phone.jpg) |
| **01E Reset link sent** ![PDF result](reference/01E_reset_link_sent_phone.png) | ![Flutter result](current/01E_reset_link_sent_light_phone.jpg) |

The email hint, body type, content margins, neutral result card, and button order were corrected toward the PDF. The Web preview opened 01B from Sign in, submitted a synthetic email, showed 01E, and returned to Sign in with its primary Back action. A separate Web walk-through confirmed Request a new link returns to the form with the email retained.

The PDF includes a simulated device status bar and bottom system indicator that Flutter Web does not render. Those elements explain the remaining vertical shift in the raw comparison. No 99/100 score is assigned. English and Kiswahili were exercised in light and dark by widget tests; only English light has a matched PDF screenshot pair.

API behavior is tested separately with MockClient and Laravel feature tests. The client shows 01E only after the API returns `accepted: true`. Invalid email, unaccepted response, rate limit, and loading do not show the success state. Laravel returns identical generic JSON for known and unknown addresses and sends no mail for the unknown address. Production email delivery and opening the link remain unverified.
