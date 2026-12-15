# Security Policy

## Supported Versions

Security fixes are provided for the latest release of GitStride (macOS GitHub Release and iOS App Store builds) and the `main` branch of the optional Cloudflare Worker in `Automation/`.

| Version | Supported |
| --- | --- |
| Latest release (`1.0.x`) | Yes |
| Older releases | No |

## Reporting a Vulnerability

Please **do not** report security vulnerabilities through public GitHub issues.

Instead, report them privately using GitHub Security Advisories:

- https://github.com/zwyyy456/GitStride/security/advisories/new

If private vulnerability reporting is unavailable, please reach out via the support page at https://gitstride.hyperseek.tech/support without posting sensitive details publicly.

When reporting, please include:

- A clear description of the issue and affected component (macOS app, iOS app, or `Automation/` Worker)
- Steps to reproduce or a proof of concept
- Potential impact and any suggested remediation

You can expect an initial acknowledgment within 7 days.

## Security & Privacy Scope

- **Credentials:** OAuth tokens are stored in Apple Keychain. On macOS GitHub Release builds, GitStride can also reuse existing `gh` CLI credentials when configured.
- **Local cache:** Local project snapshots cached on device for fast navigation may contain unencrypted private project data protected by OS-level disk encryption (FileVault / iOS Data Protection).
- **PR automation:** The optional Cloudflare Worker uses separate authorization and can be self-hosted on your own Cloudflare account.

For details on permissions and data handling, see https://gitstride.hyperseek.tech/privacy.
