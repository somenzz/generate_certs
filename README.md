# Local HTTPS Certificate Generator

[中文版](README-zh.md)

This project provides an automated bash script to generate a custom Root CA and server certificates for local area network (LAN) usage. It generates SSL certificates that support both IP address and domain name access (via Subject Alternative Names, SAN).

## Prerequisites

- **macOS:** `openssl` is required. It is usually pre-installed on macOS, but can also be installed via Homebrew (`brew install openssl`).
- **Windows:** Since this is a Bash script, you need an environment that can run Bash scripts and has `openssl` available. The easiest method is to install [Git for Windows](https://gitforwindows.org/) which comes with Git Bash (containing both `bash` and `openssl`).

## Usage Instructions

### On macOS

1. Open the **Terminal** application.
2. Navigate to your project directory:
   ```bash
   cd /path/to/generate_certs
   ```
3. Make the script executable (only needed once):
   ```bash
   chmod +x main.sh
   ```
4. Run the script:
   ```bash
   ./main.sh
   ```

### On Windows

1. Install [Git for Windows](https://gitforwindows.org/) if you don't have it installed.
2. Open the `generate_certs` folder in Windows File Explorer.
3. Right-click anywhere inside the empty space of the folder and select **Open Git Bash here** (on Windows 11, you may need to click **Show more options** first).
4. In the Git Bash terminal, run the script:
   ```bash
   ./main.sh
   ```

### Running the Script

When you execute the script, you will be prompted to enter specific details:

1. **Target Server LAN IP Address:** (Required) e.g., `192.168.1.100`
2. **Target Server Local Domain:** (Optional) e.g., `dev.mycompany.local`. You can just press Enter to leave this blank if you only intend to access via IP.

The script will securely generate the following key files:

- `my_rootCA.key` / `my_rootCA.pem`: Your newly created Root Certificate Authority files.
- `server.key` / `server.crt`: The SSL certificate and private key to be used by your web server (if a domain is provided, these will be named e.g., `yourdomain.key` / `yourdomain.crt`).

---

## Trusting the Root CA

To prevent browsers (Chrome, Edge, Safari, etc.) from showing "Not Secure" warnings, you **must** install and trust the generated Root CA (`my_rootCA.pem`) on the client machine(s) that will be accessing your site.

### macOS

1. Open the project folder in Finder.
2. Double-click the `my_rootCA.pem` file. This action will automatically open the **Keychain Access** app.
   - _Alternative: Open Keychain Access, select the "System" keychain from the sidebar, and drag-and-drop the file in._
3. Locate the newly imported certificate named **"MyCompany Root CA"**.
4. Double-click on the certificate to open its properties window.
5. Expand the **Trust** section.
6. Change the "When using this certificate" dropdown to **Always Trust**.
7. Close the properties window (you will be prompted to enter your Mac password or use Touch ID to confirm the change).

### Windows

1. Open the project folder in File Explorer.
2. Right-click the `my_rootCA.pem` file and click **Rename**. Change the file extension from `.pem` to `.crt` (e.g., `my_rootCA.crt`). _Note: Make sure you have file extensions displayed in Windows to do this._
3. Double-click the renamed `my_rootCA.crt` file.
4. Click the **Install Certificate...** button at the bottom of the General tab.
5. Set the Store Location to **Local Machine** (or Current User) and click **Next**.
6. Select **Place all certificates in the following store**.
7. Click the **Browse...** button and select **Trusted Root Certification Authorities**.
8. Click **OK**, then **Next**, and finally **Finish**.
9. A security warning might appear asking if you are sure you want to install the certificate. Click **Yes**.

---

## Deployment Configuration

Now that your files are generated and your Root CA is trusted by your browser, deploy the server certificate (e.g., `server.crt` or `yourdomain.crt`) and private key (e.g., `server.key` or `yourdomain.key`) to your local development server.

- **Example config for Nginx:**

  ```nginx
  server {
      listen 443 ssl;
      server_name 192.168.1.100 dev.mycompany.local;

      ssl_certificate     /path/to/generate_certs/server.crt;
      ssl_certificate_key /path/to/generate_certs/server.key;

      # ... your other site configurations ...
  }
  ```

_Reminder: If you configured the certificate with a local domain name, ensure your client machine's `hosts` file (`/etc/hosts` or `C:\Windows\System32\drivers\etc\hosts`) correctly maps that domain to your server's IP address._
