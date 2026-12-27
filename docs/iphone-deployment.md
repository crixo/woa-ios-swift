The application could not be launched because the Developer App Certificate is not trusted.
Recovery Suggestion: Verify that the Developer App certificate for your account is trusted on your device. Open Settings on the device and navigate to General -> VPN & Device Management, then select your Developer App certificate to trust it.


Check the app you actually built, because your Mac may hold several certificates. Build for your iPhone in Xcode, then run this in Terminal (replace `YourApp`):

```bash
APP=$(ls -td ~/Library/Developer/Xcode/DerivedData/YourApp-*/Build/Products/Debug-iphoneos/YourApp.app | head -1)

# Who signed it
codesign -dvvv "$APP" 2>&1 | grep -E 'Authority|TeamIdentifier'

# How long the provisioning profile lasts
security cms -D -i "$APP/embedded.mobileprovision" | grep -A1 -E 'TeamName|CreationDate|ExpirationDate'
```

| What you see | Meaning |
|---|---|
| `Authority=Apple Development: …`, followed by `Apple Worldwide Developer Relations…` and `Apple Root CA` | Issued by Apple |
| A single `Authority` with your own name for it, and `TeamIdentifier=not set` | Self-signed, for example with OpenSSL |
| Profile expires **7 days** after creation | Free Personal Team |
| Profile lasts up to a year | Paid account |

To list the signing identities installed on your Mac:

```bash
security find-identity -p codesigning
```

A certificate is self-signed if its issuer is the same as its subject. In **Keychain Access**, opening such a certificate shows it as self-signed.

In Xcode, you can also look at your target's **Signing & Capabilities** tab: the **Team** should end in **(Personal Team)**.