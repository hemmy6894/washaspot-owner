# Router setup production captures against handoff sheets

| Handoff sheet 08: installer setup | User's production capture before local fix |
| --- | --- |
| ![Approved installer setup](reference/handoff-08.png) | ![Production installer setup](current/08b_installer_setup_production.png) |

The production capture shows the hard-coded `Router 04` and a Start setup action even though the server returns `ROUTER_BOOTSTRAP_UNAVAILABLE`. The local Flutter and Laravel changes use the registered router name and expose `automatic_setup_available` to select manual connection directly. The handoff sheet contains four screens, so this is not yet a cropped, matching-viewport fidelity score.

| Handoff sheet 09: checking router setup | User's production capture before local fix |
| --- | --- |
| ![Approved router checks](reference/handoff-09.png) | ![Production router checks](current/09_router_checks_production.png) |

The production capture shows guest sign-in and accounting as waiting before either check was requested. The local change distinguishes `Not checked yet`, `PENDING`, `FAILED`, `UNVERIFIED`, and `PASSED`; it uses the approved soft surfaces and a left status bar. Full guest readiness remains blocked by the backend's missing guest-session and accounting evidence. These screenshots are evidence of the mismatch, **not** evidence that the corrected build has been visually verified in production.

| Handoff sheet 09 | User's capture after the corrected Web build was published |
| --- | --- |
| ![Approved router checks](reference/handoff-09.png) | ![Deployed router checks](current/09_router_checks_after_deployment.png) |

The later production capture shows `Router 01H · Mikocheni`, a passed private check, an `UNVERIFIED` guest check, and accounting accurately marked `Not checked yet`. It confirms the earlier hard-coded name and untouched-check label defects were corrected in the deployed app. The capture is 624 × 1196 pixels and the reference is a 1270 × 824 multi-screen sheet, so this is **not** a matching-viewport 99/100 visual pass. A subsequent local fix allows accounting to run even when guest sign-in is unverified; that fix is not depicted in this production capture.
