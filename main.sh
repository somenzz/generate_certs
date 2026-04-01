#!/bin/bash

# =================================================================
# Local LAN Custom CA and HTTPS Certificate Generator (Supports IP & Domain)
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
echo -e "${GREEN}      Local LAN HTTPS Certificate Generator       ${NC}"
echo -e "${GREEN}==================================================${NC}\n"

# 1. Get user input
read -p "Enter the target server's LAN IP address (Required, e.g., 192.168.1.100): " SERVER_IP
if [ -z "$SERVER_IP" ]; then
    echo -e "${RED}Error: IP address cannot be empty. Exiting.${NC}"
    exit 1
fi

read -p "Enter the target server's local domain (Optional, e.g., dev.mycompany.local, press Enter to skip): " SERVER_DOMAIN

if [ -n "$SERVER_DOMAIN" ]; then
    SRV_KEY="${SERVER_DOMAIN}.key"
    SRV_CSR="${SERVER_DOMAIN}.csr"
    SRV_CERT="${SERVER_DOMAIN}.crt"
fi

echo ""

# 2. Process Root CA
generate_ca() {
    echo -e "${YELLOW}[1/3] Generating a new custom Root CA...${NC}"
    openssl genrsa -out "$CA_KEY" 4096 2>/dev/null
    openssl req -x509 -new -nodes -key "$CA_KEY" -sha256 -days "$DAYS_VALID" -out "$CA_CERT" \
        -subj "/C=CN/O=MyCompany/CN=MyCompany Root CA" 2>/dev/null
    echo -e "${GREEN}Root CA generated successfully! (${CA_KEY}, ${CA_CERT})${NC}\n"
}

if [ -f "$CA_KEY" ] && [ -f "$CA_CERT" ]; then
    echo -e "${YELLOW}>> Detected existing Root CA certificate (${CA_CERT}) in the current directory.${NC}"
    read -p "Do you want to regenerate the Root CA? (Warning: Regenerating will invalidate previously issued client certificates) [y/N]: " RECREATE_CA
    if [[ "$RECREATE_CA" =~ ^[Yy]$ ]]; then
        generate_ca
    else
        echo -e "${GREEN}[1/3] Skipping Root CA generation, using existing CA certificate.${NC}\n"
    fi
else
    generate_ca
fi

# 3. Determine Common Name (CN) and generate CSR
if [ -n "$SERVER_DOMAIN" ]; then
    COMMON_NAME="$SERVER_DOMAIN"
else
    COMMON_NAME="$SERVER_IP"
fi

echo -e "${YELLOW}[2/3] Generating server private key and Certificate Signing Request (CSR)...${NC}"
openssl genrsa -out "$SRV_KEY" 2048 2>/dev/null
openssl req -new -key "$SRV_KEY" -out "$SRV_CSR" \
    -subj "/C=CN/O=MyCompany/CN=$COMMON_NAME" 2>/dev/null
echo -e "${GREEN}Server private key and CSR generated successfully!${NC}\n"


# 4. Dynamically generate SAN extension config file (including IP and domain)
echo -e "${YELLOW}>> Dynamically generating SAN extension configuration file...${NC}"
cat > "$EXT_FILE" <<EOF
authorityKeyIdentifier=keyid,issuer
basicConstraints=CA:FALSE
keyUsage = digitalSignature, nonRepudiation, keyEncipherment, dataEncipherment
subjectAltName = @alt_names

[alt_names]
IP.1 = $SERVER_IP
EOF

# If the user entered a domain, append it to the SAN extension
if [ -n "$SERVER_DOMAIN" ]; then
    echo "DNS.1 = $SERVER_DOMAIN" >> "$EXT_FILE"
fi

# 5. Issue formal certificate using CA
echo -e "${YELLOW}[3/3] Issuing formal server certificate using Root CA...${NC}"
openssl x509 -req -in "$SRV_CSR" -CA "$CA_CERT" -CAkey "$CA_KEY" -CAcreateserial \
    -out "$SRV_CERT" -days "$DAYS_VALID" -sha256 -extfile "$EXT_FILE" 2>/dev/null

echo -e "${GREEN}Server certificate issued successfully! (${SRV_CERT})${NC}\n"

# 6. Clean up temporary files
rm -f "$SRV_CSR" "$EXT_FILE" "${CA_CERT%.*}.srl"

# 7. Final instructions output
echo -e "${GREEN}==================================================${NC}"
echo -e "${GREEN}🎉 Certificate generated! This certificate supports the following access methods:${NC}"
echo -e "  - IP access:     https://$SERVER_IP"
if [ -n "$SERVER_DOMAIN" ]; then
echo -e "  - Domain access: https://$SERVER_DOMAIN"
fi
echo -e "${GREEN}==================================================${NC}"
echo -e "Deployment Instructions:"
echo -e "1. Configure ${YELLOW}$SRV_CERT${NC} (Public Key) and ${YELLOW}$SRV_KEY${NC} (Private Key) in your Web Server (e.g., Nginx, Apache, Tomcat, etc.)."
echo -e "2. Instruct users who need to access the service to install and trust the ${YELLOW}$CA_CERT${NC} root certificate in their systems."
if [ -n "$SERVER_DOMAIN" ]; then
echo -e "3. If accessing via domain name, ensure the user's hosts file or LAN DNS resolves $SERVER_DOMAIN to $SERVER_IP."
fi