# 局域网 HTTPS 证书一键生成脚本

[English Version](README.md)

本项目提供了一个自动化的 Bash 脚本，用于在局域网 (LAN) 环境下生成自定义的 Root CA（根证书机构）和服务器证书。它生成的 SSL 证书同时支持 IP 地址和域名访问（通过 Subject Alternative Names, SAN 实现）。

## 准备工作

- **macOS:** 需要安装 `openssl`。macOS 通常已预装该工具，由于版本问题或其他原因，你也可以通过 Homebrew 安装 (`brew install openssl`)。
- **Windows:** 因为这是一个 Bash 脚本，你需要一个可以运行 Bash 并包含 `openssl` 的环境。最简单的方法是安装 [Git for Windows](https://gitforwindows.org/)，它自带了 Git Bash（包含了 `bash` 和 `openssl`）。

## 使用指南

### 在 macOS 上运行

1. 打开 **终端 (Terminal)** 应用程序。
2. 进入你的项目目录：
   ```bash
   cd /path/to/generate_certs
   ```
3. 赋予脚本执行权限（仅需执行一次）：
   ```bash
   chmod +x main.sh
   ```
4. 运行脚本：
   ```bash
   ./main.sh
   ```

### 在 Windows 上运行

1. 如果尚未安装，请先安装 [Git for Windows](https://gitforwindows.org/)。
2. 在 Windows 资源管理器中打开 `generate_certs` 文件夹。
3. 在文件夹的空白处右键单击，选择 **Open Git Bash here**（在 Windows 11 上，你可能需要先点击“显示更多选项”）。
4. 在弹出的 Git Bash 终端中运行脚本：
   ```bash
   ./main.sh
   ```

### 运行脚本过程

执行该脚本后，系统会提示你输入一些特定信息：

1. **目标服务器局域网 IP 地址:** (必填) 例如，`192.168.1.100`
2. **目标服务器本地域名:** (选填) 例如，`dev.mycompany.local`。如果你只打算通过 IP 访问，可以直接按回车键跳过。

脚本将安全地生成以下密钥文件：

- `my_rootCA.key` / `my_rootCA.pem`: 新创建的根证书 (Root CA) 文件。
- `server.key` / `server.crt`: 供你的 Web 服务器使用的 SSL 证书和私钥（如果提供了域名，则会以该域名为前缀命名，如 `yourdomain.key` / `yourdomain.crt`）。

---

## 信任 Root CA

为了防止浏览器（Chrome、Edge、Safari 等）显示“不安全”或拦截访问的警告，你**必须**在所有需要访问该网站的客户端机器上安装并信任刚才生成的 Root CA 证书 (`my_rootCA.pem`)。

### macOS 操作步骤

1. 在访达 (Finder) 中打开项目文件夹。
2. 双击 `my_rootCA.pem` 文件。这会自动打开 **钥匙串访问 (Keychain Access)** 应用。
   - _替代方法：打开“钥匙串访问”，从侧边栏选择“系统”钥匙串，然后将文件拖放进去。_
3. 找到名为 **"MyCompany Root CA"** 的新导入证书。
4. 双击该证书打开其属性窗口。
5. 展开 **信任 (Trust)** 部分。
6. 将“使用此证书时”下拉菜单更改为 **始终信任 (Always Trust)**。
7. 关闭属性窗口（系统会提示你输入 Mac 密码或使用触控 ID 来确认更改）。

### Windows 操作步骤

1. 在文件资源管理器中打开项目文件夹。
2. 右键单击 `my_rootCA.pem` 文件并选择**重命名**。将文件扩展名从 `.pem` 更改为 `.crt`（例如，`my_rootCA.crt`）。_注意：为了进行此项更改，请确保你的 Windows 已开启显示文件扩展名。_
3. 双击已重命名的 `my_rootCA.crt` 文件。
4. 在“常规”选项卡的底部，点击 **安装证书... (Install Certificate...)** 按钮。
5. 将“存储位置”设置为 **本地计算机 (Local Machine)**（或当前用户），然后点击 **下一页 (Next)**。
6. 选择 **将所有的证书都放入下列存储 (Place all certificates in the following store)**。
7. 点击 **浏览... (Browse...)** 按钮，选择 **受信任的根证书颁发机构 (Trusted Root Certification Authorities)**。
8. 点击 **确定 (OK)**，然后点击 **下一页 (Next)**，最后点击 **完成 (Finish)**。
9. 此时可能会出现安全警告，询问你是否确定要安装该证书，点击 **是 (Yes)** 即可。

---

## 部署与配置

现在文件已生成且根证书已被浏览器信任，接下来请将服务器证书（如 `server.crt` 或 `yourdomain.crt`）和私钥（如 `server.key` 或 `yourdomain.key`）部署到你的本地开发服务器中。

- **Nginx 配置示例:**

  ```nginx
  server {
      listen 443 ssl;
      server_name 192.168.1.100 dev.mycompany.local;

      ssl_certificate     /path/to/generate_certs/server.crt;
      ssl_certificate_key /path/to/generate_certs/server.key;

      # ... 你的其他站点配置 ...
  }
  ```

_温馨提示：如果你配置了带有本地域名的证书，请确保客户端机器的 `hosts` 文件（`/etc/hosts` 或 `C:\Windows\System32\drivers\etc\hosts`）已正确将该域名映射到服务器的 IP 地址。_
