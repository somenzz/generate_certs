#!/bin/bash

# =================================================================
# 通用局域网自定义 CA 及 HTTPS 证书一键生成脚本 (支持 IP & 域名)
# =================================================================

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

CA_KEY="my_rootCA.key"
CA_CERT="my_rootCA.pem"
SRV_KEY="server.key"
SRV_CSR="server.csr"
SRV_CERT="server.crt"
EXT_FILE="v3.ext"
DAYS_VALID=3650

echo -e "${GREEN}==================================================${NC}"
echo -e "${GREEN}      通用局域网 HTTPS 证书自动化生成工具         ${NC}"
echo -e "${GREEN}==================================================${NC}\n"

# 1. 获取用户输入
read -p "请输入目标服务器的局域网 IP 地址 (必填，例如 192.168.1.100): " SERVER_IP
if [ -z "$SERVER_IP" ]; then
    echo -e "${RED}错误：IP 地址不能为空，脚本退出。${NC}"
    exit 1
fi

read -p "请输入目标服务器的本地域名 (可选，例如 dev.mycompany.local，直接回车跳过): " SERVER_DOMAIN

if [ -n "$SERVER_DOMAIN" ]; then
    SRV_KEY="${SERVER_DOMAIN}.key"
    SRV_CSR="${SERVER_DOMAIN}.csr"
    SRV_CERT="${SERVER_DOMAIN}.crt"
fi

echo ""

# 2. 处理 Root CA
generate_ca() {
    echo -e "${YELLOW}[1/3] 正在生成全新的专属根证书 (Root CA)...${NC}"
    openssl genrsa -out "$CA_KEY" 4096 2>/dev/null
    openssl req -x509 -new -nodes -key "$CA_KEY" -sha256 -days "$DAYS_VALID" -out "$CA_CERT" \
        -subj "/C=CN/O=MyCompany/CN=MyCompany Root CA" 2>/dev/null
    echo -e "${GREEN}Root CA 生成完毕！(${CA_KEY}, ${CA_CERT})${NC}\n"
}

if [ -f "$CA_KEY" ] && [ -f "$CA_CERT" ]; then
    echo -e "${YELLOW}>> 检测到当前目录下已存在 Root CA 证书 (${CA_CERT})。${NC}"
    read -p "是否需要重新生成 Root CA？(警告: 重新生成会导致以前签发的客户端证书失效) [y/N]: " RECREATE_CA
    if [[ "$RECREATE_CA" =~ ^[Yy]$ ]]; then
        generate_ca
    else
        echo -e "${GREEN}[1/3] 跳过 Root CA 生成，使用现有的 CA 证书。${NC}\n"
    fi
else
    generate_ca
fi

# 3. 确定通用名称 (CN) 并生成 CSR
if [ -n "$SERVER_DOMAIN" ]; then
    COMMON_NAME="$SERVER_DOMAIN"
else
    COMMON_NAME="$SERVER_IP"
fi

echo -e "${YELLOW}[2/3] 正在生成服务器私钥及证书请求 (CSR)...${NC}"
openssl genrsa -out "$SRV_KEY" 2048 2>/dev/null
openssl req -new -key "$SRV_KEY" -out "$SRV_CSR" \
    -subj "/C=CN/O=MyCompany/CN=$COMMON_NAME" 2>/dev/null
echo -e "${GREEN}服务器私钥和 CSR 生成完毕！${NC}\n"


# 4. 动态生成 SAN 扩展配置文件 (包含 IP 和 域名)
echo -e "${YELLOW}>> 正在动态生成 SAN 扩展配置文件...${NC}"
cat > "$EXT_FILE" <<EOF
authorityKeyIdentifier=keyid,issuer
basicConstraints=CA:FALSE
keyUsage = digitalSignature, nonRepudiation, keyEncipherment, dataEncipherment
subjectAltName = @alt_names

[alt_names]
IP.1 = $SERVER_IP
EOF

# 如果用户输入了域名，则追加到 SAN 扩展中
if [ -n "$SERVER_DOMAIN" ]; then
    echo "DNS.1 = $SERVER_DOMAIN" >> "$EXT_FILE"
fi

# 5. 用 CA 签发正式证书
echo -e "${YELLOW}[3/3] 正在使用 Root CA 签发服务器正式证书...${NC}"
openssl x509 -req -in "$SRV_CSR" -CA "$CA_CERT" -CAkey "$CA_KEY" -CAcreateserial \
    -out "$SRV_CERT" -days "$DAYS_VALID" -sha256 -extfile "$EXT_FILE" 2>/dev/null

echo -e "${GREEN}服务器证书签发成功！(${SRV_CERT})${NC}\n"

# 6. 清理临时文件
rm -f "$SRV_CSR" "$EXT_FILE" "${CA_CERT%.*}.srl"

# 7. 最终指引输出
echo -e "${GREEN}==================================================${NC}"
echo -e "${GREEN}🎉 证书已生成！该证书同时支持以下访问方式：${NC}"
echo -e "  - IP 访问: https://$SERVER_IP"
if [ -n "$SERVER_DOMAIN" ]; then
echo -e "  - 域名访问: https://$SERVER_DOMAIN"
fi
echo -e "${GREEN}==================================================${NC}"
echo -e "部署指引："
echo -e "1. 将 ${YELLOW}$SRV_CERT${NC} (公钥) 和 ${YELLOW}$SRV_KEY${NC} (私钥) 配置到你的 Web 服务器 (如 Nginx, Apache, Tomcat 等)。"
echo -e "2. 让需要访问该服务的用户在系统中安装并信任 ${YELLOW}$CA_CERT${NC} 根证书。"
if [ -n "$SERVER_DOMAIN" ]; then
echo -e "3. 如果使用域名访问，请确保用户的 hosts 文件或局域网 DNS 已将 $SERVER_DOMAIN 解析至 $SERVER_IP。"
fi