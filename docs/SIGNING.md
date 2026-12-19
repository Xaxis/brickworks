# Signing the Mac and Windows apps

A Mac and Windows warn about the app the first time it opens, because nothing
is signed with a certificate yet. The pipeline is ready. Once the owner has
the accounts below and their keys are in `.env` on the build machine, the
next `tools/release/desktop.sh` build signs on its own, with no flag. A
system with no keys builds unsigned, as today, and its build says why:

```
signing: macOS: unsigned: no Developer ID in .env (ad hoc: Open Anyway at first launch);
         Windows: unsigned: no Azure Trusted Signing in .env (SmartScreen asks once)
```

What a person sees until then:

- **macOS** says it cannot check the app for malicious software. The person
  opens System Settings > Privacy & Security and clicks **Open Anyway**, once.
- **Windows** shows SmartScreen's "Windows protected your PC". The person
  clicks **More info** > **Run anyway**, once.

## What the owner sets up

| | Apple Developer Program | Azure Trusted Signing |
|---|---|---|
| Cost | $99 a year | $9.99 a month (Basic: 5,000 signatures) |
| Identity check | Apple's, for an individual or an organisation (an organisation needs a D-U-N-S number, which is free but can take days) | Microsoft's, for an individual or an organisation, a few days at most. Check that it is offered where you live (it opened to the US and Canada first) |
| Name a person sees | "Developer ID Application: *your name or your organisation* (TEAMID)" | the validated name, in the Windows prompts and the file's properties |
| Keys for `.env` | 5 | 6 |

### macOS: a Developer ID, and notarisation

1. **Join the Apple Developer Program**:
   https://developer.apple.com/programs/enroll/. Sign in with an Apple ID
   that has two-factor authentication on, choose Individual or Organisation,
   and pay the $99. Approval takes up to two days.
2. **Create a Developer ID Application certificate.** Only the account
   holder can do this. No Mac is needed. Make the request here:

   ```sh
   openssl req -new -newkey rsa:2048 -nodes -keyout developer-id.key \
     -out developer-id.csr -subj "/CN=Brickworks Developer ID/C=US"
   ```

   Then open https://developer.apple.com/account/resources/certificates,
   click **+**, choose **Developer ID Application** (profile type G2 Sub-CA),
   upload `developer-id.csr`, and download `developerID_application.cer`.
   Join the certificate and its key in one `.p12`, with a password you choose.
   rcodesign reads only the older encryption, so keep `-legacy`:

   ```sh
   openssl x509 -inform DER -in developerID_application.cer -out developer-id.pem
   openssl pkcs12 -export -legacy -inkey developer-id.key -in developer-id.pem \
     -out developer-id.p12 -passout pass:CHOOSE-ONE
   ```

   On a Mac you can do the same in Xcode instead: Settings > Accounts >
   Manage Certificates > **+** > Developer ID Application, then export it
   from Keychain Access as a `.p12`, which uses that encryption already.
3. **Create an App Store Connect API key**, for notarisation. In App Store
   Connect, open Users and Access > Integrations > App Store Connect API >
   Team Keys and click **+**. Give it the **Developer** role. Download the
   `AuthKey_XXXXXXXXXX.p8` file; Apple lets you download it only once. Note
   its **Key ID** and the **Issuer ID** shown above the list.
4. **Put the files on the build machine**, for example in
   `~/.config/brickworks/signing/` with mode 600. Then add to `.env`:

   ```sh
   APPLE_SIGN_P12=/home/.../signing/developer-id.p12
   APPLE_SIGN_P12_PASSWORD=CHOOSE-ONE
   APPLE_NOTARY_KEY=/home/.../signing/AuthKey_XXXXXXXXXX.p8
   APPLE_NOTARY_KEY_ID=XXXXXXXXXX
   APPLE_NOTARY_ISSUER=xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx
   ```

All five keys are needed. With only some of them, the build refuses to
start. That is on purpose: a Mac app that is signed but not notarised still
gets the warning.

### Windows: Azure Trusted Signing

1. **Get an Azure subscription** (pay as you go): https://portal.azure.com.
2. **Create a Trusted Signing account.** In the portal, search for Trusted
   Signing Accounts (newer pages call it Artifact Signing), click **Create**,
   choose a region, and pick the **Basic** tier. On its Overview page, note
   the **account name** and the **Account URI**, for example
   `https://eus.codesigning.azure.net/`.
3. **Verify your identity.** Under Access control (IAM), give yourself the
   *Trusted Signing Identity Verifier* role. Then open Identity validation >
   **New identity** > **Public**, choose Individual or Organisation, and
   submit. Microsoft checks it, usually within a few days.
4. **Create a certificate profile.** Once the check has passed, open
   Certificate profiles > **Create** > **Public Trust**, pick the validated
   identity, and name the profile, for example `brickworks`.
5. **Give the build machine a sign-in of its own.** In Microsoft Entra ID,
   open App registrations > **New registration** and name it
   `brickworks-signing`. Note its **Application (client) ID** and
   **Directory (tenant) ID**. Then open Certificates & secrets > **New client
   secret** and copy its **Value**; it is shown only once. Back on the
   Trusted Signing account, under Access control (IAM), give this app the
   *Trusted Signing Certificate Profile Signer* role, and nothing else.
6. **Add to `.env`**:

   ```sh
   AZURE_TENANT_ID=xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx
   AZURE_CLIENT_ID=xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx
   AZURE_CLIENT_SECRET=the secret's value
   AZURE_SIGNING_ENDPOINT=https://eus.codesigning.azure.net/
   AZURE_SIGNING_ACCOUNT=the account name
   AZURE_SIGNING_PROFILE=brickworks
   ```

A client secret expires (two years at most). Make a new one before then, or
the next build stops with "no access token". If you sign with a certificate
from a CA on a token instead, `WINDOWS_SIGN_COMMAND`, a command that signs
`{file}` in place, takes the place of all six keys.

Even when it is signed, SmartScreen can warn for the first few weeks. It
learns a publisher's reputation from downloads, and since 2024 no kind of
certificate skips that.

## What the build does with them

Each package is signed on the build machine (`tools/release.py`), before
anything is hashed:

- **macOS** (rcodesign, pinned and fetched by the tool, running on Linux):
  the app and its launcher are signed with the Developer ID and the hardened
  runtime, with the one entitlement the engine's preset gives. The app goes
  to Apple's notary service, and the ticket is stapled to it. The disk image
  is then signed, notarised and stapled as well.
- **Windows** (jsign, in a Java of its own, both pinned and fetched by the
  tool): `Brickworks.exe` and `Brickworks.console.exe` are signed before the
  installer packs them. The uninstaller is signed as the installer is made,
  and the installer last. Every signature is timestamped by Microsoft's
  server, so it stays valid after the certificate's own short life. The
  build fails if any program still has no signature.

Then `SHA256SUMS` and `latest.json`, the update feed, are written. The
update feed carries each package's SHA-256 and is signed by the update keys,
which never leave this machine. That is why signing happens here, and not in
the releases repository's workflow with keys kept as GitHub secrets: a
package signed after the feed was written would fail every installed copy's
update. The Windows program inside the installer also has to be signed
before the installer is made.

`tools/release.py readback` then fails a disk image that is not signed with
the Developer ID or has no notarisation ticket. On real Macs and Windows,
`real_systems.sh` runs the releases repository's `release.yml`, which holds a
signed build to Apple's and Microsoft's own verdicts:

- On macOS, `spctl --assess` must accept the app and the disk image,
  `xcrun stapler validate` must find both tickets, and the app must have the
  hardened runtime.
- On Windows, `Get-AuthenticodeSignature` must say **Valid** for the
  installer, both programs and the uninstaller.

A signed build that fails any of these fails the run. An unsigned build is
reported as `unsigned: no ...` with the question a person will be asked.

`desktop.sh --sign` refuses to build unless both systems will be signed.
`--unsigned` signs nothing, whatever `.env` holds. A nightly build is never
signed.

## After the first signed release

When both systems are signed, the owner decides whether to turn macOS and
Windows on, as docs/RELEASING.md step 6 describes. The download page then
drops its Open Anyway and Run anyway steps.
