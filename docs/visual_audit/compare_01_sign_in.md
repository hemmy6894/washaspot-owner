# Page 01 · Owner sign-in and 01A · Email sign-in code

Both pairs use a 393 × 844 phone viewport. The reference images are rendered from page 2 of the approved handoff PDF. The running screenshots use the same sign-in/MFA widgets in a local Flutter Web fixture with light theme and English. Fixture credentials and code are synthetic; this visual preview makes no production API calls.

| Approved PDF | Running Flutter Web |
| --- | --- |
| **01 Sign in** ![PDF sign-in](reference/01_sign_in_phone.png) | ![Flutter sign-in](current/01_sign_in_light_phone.jpg) |
| **01A Verify it’s you** ![PDF verification](reference/01A_verify_phone.png) | ![Flutter verification](current/01A_verify_light_phone.jpg) |

The sign-in field, button, action order, color roles and page spacing follow the handoff. The password visibility icon found in the earlier capture was removed to match the approved field. The MFA state now has the PDF’s back arrow, six separate code boxes, and a neutral bordered help card. The back arrow was clicked in the Web preview and returned to Sign in.

The PDF includes a simulated system status bar and bottom navigation indicator; Flutter Web does not render those OS elements. This shifts the content vertically in the raw 393 × 844 comparison, so these captures are evidence of a visual review but do **not** establish a 99/100 score. Dark-mode sign-in was also captured in [the current Web preview](current/01_sign_in_dark_phone.jpg); the approved source sheet for this workflow is light only. Kiswahili was checked by widget test, not with a matched PDF screenshot.

API behavior is verified separately with local MockClient and Laravel feature tests. No real owner credentials, production MFA email, or production token were used for this visual comparison.
